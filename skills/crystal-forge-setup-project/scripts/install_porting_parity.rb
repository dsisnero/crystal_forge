#!/usr/bin/env ruby
# frozen_string_literal: true

# Install or update the dsisnero/porting porting-parity skill, resolve the
# verified porting CLI, and verify the capabilities required by the workflow.
# Cross-platform: uses only the Ruby standard library and the gh CLI.

require "json"
require "open3"
require "optparse"
require "rbconfig"

AGENT = ENV.fetch("PORTING_AGENT", "opencode")
SCOPE = ENV.fetch("PORTING_SCOPE", "user")
SKILL_NAME = "porting-parity"
REPO = "dsisnero/porting"
REQUIRED_CAPABILITIES = %w[
  native_discovery
  typed_extraction
  sqlite
  typed_reconcile
  process_verification
].freeze

def parse_options(argv)
  options = { agent: AGENT, scope: SCOPE, mode: "install" }
  parser = OptionParser.new do |opts|
    opts.banner = "Usage: install_porting_parity.rb [options]"
    opts.on("--agent AGENT", "Host agent passed to `gh skill` (default: $PORTING_AGENT or opencode)") { |v| options[:agent] = v }
    opts.on("--scope SCOPE", "user or project (default: $PORTING_SCOPE or user)") { |v| options[:scope] = v }
    opts.on("--update", "Update the installed porting-parity skill instead of installing") { options[:mode] = "update" }
    opts.on("--check-only", "Only resolve and verify an already installed porting-parity skill") { options[:mode] = "check" }
    opts.on("-h", "--help", "Show this help") do
      puts opts
      exit 0
    end
  end
  parser.parse!(argv)
  options
rescue OptionParser::ParseError => error
  warn error.message
  exit 2
end

def run!(*command)
  system(*command)
  $?.success?
end

def capture!(*command)
  out, err, status = Open3.capture3(*command)
  [out, err, status.success?]
rescue Errno::ENOENT
  ["", "command not found: #{command.first}", false]
end

def skill_directory(agent)
  candidates = []
  candidates << ENV["PORTING_SKILL_DIR"] if ENV["PORTING_SKILL_DIR"] && !ENV["PORTING_SKILL_DIR"].empty?
  case agent
  when "opencode"
    candidates << File.join(Dir.home, ".config", "opencode", "skills", SKILL_NAME)
  when "codex", "github-copilot"
    candidates << File.join(Dir.home, ".agents", "skills", SKILL_NAME)
  when "claude-code"
    candidates << File.join(Dir.home, ".claude", "skills", SKILL_NAME)
  end
  [
    File.join(Dir.home, ".config", "opencode", "skills", SKILL_NAME),
    File.join(Dir.home, ".agents", "skills", SKILL_NAME),
    File.join(Dir.home, ".claude", "skills", SKILL_NAME),
    File.join(Dir.pwd, ".agents", "skills", SKILL_NAME)
  ].each { |path| candidates << path }
  candidates.compact.find { |path| File.directory?(path) }
end

options = parse_options(ARGV)

if %w[install update].include?(options[:mode])
  if capture!("gh", "--version")[2] == false
    warn "error: gh (GitHub CLI) is required to install/update porting-parity"
    exit 1
  end
  if options[:mode] == "update"
    ok = run!("gh", "skill", "update", SKILL_NAME, "--force") ||
         run!("gh", "skill", "update", "--all")
  else
    ok = run!("gh", "skill", "install", REPO, SKILL_NAME, "--agent", options[:agent], "--scope", options[:scope])
  end
  exit 1 unless ok
end

skill_dir = skill_directory(options[:agent])
unless skill_dir
  warn "error: could not find installed porting-parity skill directory"
  warn "Run: gh skill install #{REPO} #{SKILL_NAME} --agent opencode --scope user"
  exit 1
end

resolver = File.join(skill_dir, "scripts", "resolve.rb")
unless File.file?(resolver)
  warn "error: porting-parity skill is missing scripts/resolve.rb: #{resolver}"
  exit 1
end

out, err, ok = capture!(RbConfig.ruby, resolver)
unless ok
  warn "error: porting-parity resolver failed: #{err.strip}"
  exit 1
end
porting_bin = out.lines.last&.strip
if porting_bin.nil? || porting_bin.empty? || !File.file?(porting_bin)
  warn "error: resolver did not return a porting binary path: #{out.strip}"
  exit 1
end

caps_out, caps_err, caps_ok = capture!(porting_bin, "capabilities")
unless caps_ok
  warn "error: porting capabilities failed: #{caps_err.strip}"
  exit 1
end
data = JSON.parse(caps_out)
result = data["result"] || {}
missing = REQUIRED_CAPABILITIES.reject { |key| result[key] == true }
unless missing.empty?
  warn "error: porting CLI #{porting_bin} lacks capabilities: #{missing.join(', ')}"
  exit 1
end

puts "PORTING_BIN=#{porting_bin}"
puts "capability=#{result['capability']} protocol=#{result['protocol_version']}"
puts "commands=#{Array(result['commands']).join(',')}"
puts "porting-parity is installed and ready in #{skill_dir}"
