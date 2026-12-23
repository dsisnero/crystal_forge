#!/usr/bin/env ruby
# frozen_string_literal: true

# Read the deterministic Parity workflow marker from a repository and classify
# whether the repository uses the dsisnero/porting (porting-parity) workflow,
# a legacy TSV parity workflow that needs user-approved migration, or neither.
#
# Exit codes:
#   0  porting-parity workflow (marked or unambiguously detected)
#   10 legacy TSV parity signals found (ask the user before migrating)
#   11 parity workflow unknown/none (ask the user / skip parity setup)
#   2  usage or consistency error

require "fileutils"
require "json"
require "optparse"
require "pathname"

MARKER_VALUE = "porting-parity"
MARKER_SOURCE = "dsisnero/porting"
MARKER_LINE = "<!-- crystal-forge: parity-workflow=#{MARKER_VALUE} source=#{MARKER_SOURCE} -->"
MARKER_REGEX = /<!--\s*crystal-forge:\s*parity-workflow=([a-z0-9._-]+)(?:\s+source=([^\s>]+))?\s*-->/

LEGACY_SCRIPT_PATHS = %w[
  scripts/check_go_port_inventory.sh
  scripts/check_go_source_parity.sh
  scripts/check_go_test_parity.sh
  scripts/generate_go_port_inventory.sh
  scripts/generate_go_source_parity_manifest.sh
  scripts/generate_go_test_parity_manifest.sh
  scripts/ensure_parity_plan.sh
  scripts/verify_parity_adversarial.sh
].freeze

def parse_options(argv)
  options = { root: ".", json: false, write_marker: false }
  parser = OptionParser.new do |opts|
    opts.banner = "Usage: parity_workflow.rb [--root DIR] [--json] [--write-marker]"
    opts.on("--root DIR", "Repository root (default: current directory)") { |v| options[:root] = v }
    opts.on("--json", "Emit versioned JSON") { options[:json] = true }
    opts.on("--write-marker", "Write/refresh the porting-parity marker in AGENTS.md") { options[:write_marker] = true }
  end
  parser.parse!(argv)
  options
rescue OptionParser::ParseError => error
  warn error.message
  exit 2
end

def read_text(path)
  return nil unless path.file?
  text = path.read
  text.valid_encoding? ? text : text.force_encoding("UTF-8").scrub
end

def find_marker_file(root)
  %w[AGENTS.md CLAUDE.md].each do |name|
    path = root.join(name)
    return path if path.file?
  end
  nil
end

def marker_matches(text)
  return [] unless text
  text.each_line.each_with_index.filter_map do |line, index|
    match = MARKER_REGEX.match(line)
    next unless match
    { line: index + 1, workflow: match[1], source: match[2], raw: line.strip }
  end
end

def tsv_ledger_signals(root)
  Dir.glob(root.join("plans/inventory/*.tsv").to_s).sort.filter_map do |path|
    next if File.basename(path).start_with?("._")
    header = File.open(path, "r:UTF-8", &:readline) rescue nil
    next unless header
    columns = header.sub(/\A#\s*/, "").split("\t").map(&:strip)
    if columns.include?("status") && (columns.include?("source_id") || columns.include?("id") || columns.include?("crystal_refs") || columns.include?("kind"))
      "plans/inventory/#{File.basename(path)} (TSV ledger)"
    end
  end
end

def legacy_signals(root)
  signals = []
  LEGACY_SCRIPT_PATHS.each do |relative|
    signals << relative if root.join(relative).file?
  end
  signals.concat(tsv_ledger_signals(root))

  makefile = read_text(root.join("Makefile"))
  if makefile && (makefile.include?("PORT_PARSER") || makefile.include?("PARITY_SKILL_DIR"))
    signals << "Makefile (legacy parity variables)"
  end

  %w[AGENTS.md CLAUDE.md docs/resuming.md].each do |relative|
    text = read_text(root.join(relative))
    next unless text
    if text.include?("PORT_PARSER") || text.include?("PARITY_SKILL_DIR")
      signals << "#{relative} (legacy parity instructions)"
    end
  end
  signals.uniq
end

def porting_config(root)
  path = root.join("porting.json")
  return nil unless path.file?
  parsed = JSON.parse(path.read)
  return nil unless parsed.is_a?(Hash)
  seed = parsed.dig("workflow", "planning", "seed")
  if (seed.nil? || seed.to_s.empty?) && (init = root.join("plans/porting_init.json")).file?
    init_parsed = JSON.parse(init.read) rescue nil
    if init_parsed.is_a?(Hash)
      candidate = init_parsed["seed"]
      seed = candidate if candidate.is_a?(String) && !candidate.empty?
    end
  end
  {
    "path" => "porting.json",
    "source_root" => parsed["source_root"],
    "target_root" => parsed["target_root"],
    "inventory" => parsed["inventory"],
    "seed" => seed
  }
rescue JSON::ParseError
  { "path" => "porting.json", "invalid" => true }
end

def detect_seed(root, config)
  return nil unless config
  inventory = config["inventory"]
  return nil unless inventory.is_a?(Hash)
  # The seed is the committed JSON manifest under plans/inventory, not the store.
  candidates = Dir.glob(root.join("plans/inventory/*_baseline.json").to_s).sort
  chosen = candidates.find { |path| File.basename(path) == "go_baseline.json" } ||
    candidates.find { |path| File.basename(path) == "rust_baseline.json" } ||
    candidates.first
  chosen && chosen.sub(root.to_s + "/", "")
end

def detect(root)
  marker_file = find_marker_file(root)
  marker_text = read_text(marker_file) if marker_file
  matches = marker_matches(marker_text)
  distinct = matches.map { |entry| [entry[:workflow], entry[:source]] }.uniq
  issues = []
  issues << "conflicting parity-workflow markers: #{distinct.inspect}" if distinct.length > 1

  marker = matches.last
  config = porting_config(root)
  seed = detect_seed(root, config)
  legacy = legacy_signals(root)
  marker_value = marker && marker[:workflow]

  if marker_value == MARKER_VALUE && marker[:source] != MARKER_SOURCE
    issues << "marker source #{marker[:source].inspect} is not #{MARKER_SOURCE.inspect}"
  end

  porting_artifacts = !config.nil? || !seed.nil?
  parity_plan = root.join("plans/parity.md").file?
  port_layout = root.join("vendor").directory? && root.join("shard.yml").file?

  workflow, porting_project, next_action = if issues.any?
    ["unknown-parity", true, "ask-user"]
  elsif marker_value == MARKER_VALUE
    ["porting-parity", true, config ? "run-porting-gates" : "create-porting-config"]
  elsif !marker.nil?
    ["legacy-tsv", true, "ask-user-to-migrate-to-porting"]
  elsif porting_artifacts
    ["porting-parity", true, "write-marker"]
  elsif legacy.any?
    ["legacy-tsv", true, "ask-user-to-migrate-to-porting"]
  elsif parity_plan || port_layout
    ["unknown-parity", true, "ask-user"]
  else
    ["none", false, "no-parity-workflow"]
  end

  {
    "version" => 1,
    "root" => root.to_s,
    "porting_project" => porting_project,
    "workflow" => workflow,
    "marker_present" => !marker.nil?,
    "marker" => marker ? { "workflow" => marker[:workflow], "source" => marker[:source] } : nil,
    "marker_line" => marker ? marker[:raw] : nil,
    "marker_file" => marker_file ? marker_file.relative_path_from(root).to_s : nil,
    "porting_config" => config,
    "seed" => seed,
    "legacy_signals" => legacy,
    "issues" => issues,
    "next_action" => next_action
  }
end

def write_marker(root)
  config = porting_config(root)
  result = detect(root)
  unless config && !config["invalid"] && result["workflow"] == "porting-parity"
    warn "Refusing to write the marker: porting.json with the porting-parity workflow is required"
    exit 2
  end
  path = root.join("AGENTS.md")
  unless path.file?
    claude = root.join("CLAUDE.md")
    path = claude.file? ? claude : path
  end
  existing = read_text(path) || ""
  lines = existing.lines.reject { |line| MARKER_REGEX.match?(line) }
  insert_at = lines.index { |line| line.start_with?("# ") }
  if insert_at
    before = lines[0..insert_at]
    after = lines[(insert_at + 1)..] || []
    combined = before + ["\n", MARKER_LINE + "\n", "\n"] + after
  else
    combined = [MARKER_LINE + "\n", "\n"] + lines
  end
  FileUtils.mkdir_p(path.dirname)
  path.write(combined.join.gsub(/\n{3,}/, "\n\n"))
  path.to_s
end

options = parse_options(ARGV)
root = Pathname.new(options[:root]).expand_path
unless root.directory?
  warn "Root directory does not exist: #{root}"
  exit 2
end

if options[:write_marker]
  written = write_marker(root)
  result = detect(root)
  result["marker_written_to"] = written.sub(root.to_s + "/", "")
  if options[:json]
    puts JSON.pretty_generate(result)
  else
    puts "Wrote #{MARKER_LINE} to #{result['marker_written_to']}"
  end
  exit 0
end

result = detect(root)
if options[:json]
  puts JSON.pretty_generate(result)
else
  puts "workflow: #{result['workflow']}"
  puts "porting_project: #{result['porting_project']}"
  puts "marker: #{result['marker_line'] || '(none)'}"
  puts "next_action: #{result['next_action']}"
  puts "legacy_signals: #{result['legacy_signals'].join(', ')}" unless result["legacy_signals"].empty?
  puts "issues: #{result['issues'].join('; ')}" unless result["issues"].empty?
end

exit case result["workflow"]
       when "porting-parity" then 0
       when "legacy-tsv" then 10
       else 11
       end
