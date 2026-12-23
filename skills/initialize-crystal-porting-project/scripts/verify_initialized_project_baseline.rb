#!/usr/bin/env ruby
# frozen_string_literal: true

# Verify an initialized Crystal porting project's scaffolding. Cross-platform:
# uses only the Ruby standard library (no bash, wc, cmp or rg).

require "pathname"

root = Pathname.new(ARGV[0] || Dir.pwd).expand_path

class Checker
  attr_reader :failures

  def initialize(root)
    @root = root
    @failures = 0
  end

  def pass(message)
    puts "PASS: #{message}"
  end

  def fail(message)
    @failures += 1
    puts "FAIL: #{message}"
  end

  def file?(relative)
    path = @root.join(relative)
    if path.file?
      pass("#{relative} exists (#{relative})")
      true
    else
      fail("#{relative} missing (#{relative})")
      false
    end
  end

  def dir?(relative)
    path = @root.join(relative)
    if path.directory?
      pass("#{relative} exists (#{relative})")
      true
    else
      fail("#{relative} missing (#{relative})")
      false
    end
  end

  def pattern(relative, pattern, label)
    path = @root.join(relative)
    text = path.file? ? path.read : ""
    if pattern.match?(text)
      pass(label)
      true
    else
      fail(label)
      false
    end
  end

  def file_contains?(relative, pattern)
    path = @root.join(relative)
    path.file? && pattern.match?(path.read)
  end
end

checker = Checker.new(root)
puts "Verifying initialized Crystal port baseline in: #{root}"

# Makefile + required targets
checker.file?("Makefile")
%w[install update format lint test clean].each do |target|
  checker.pattern("Makefile", /^#{Regexp.escape(target)}:/, "Makefile target '#{target}' present")
end

# Ameba config
if checker.file?(".ameba.yml")
  checker.pattern(".ameba.yml", /^Version:\s*"?[^"\n]+"?$/, ".ameba.yml has Version")
  checker.pattern(".ameba.yml", /^Excluded:/, ".ameba.yml has Excluded block")
  %w[lib/**/* temp/**/* vendor/**/*].each do |path|
    checker.pattern(".ameba.yml", Regexp.new(Regexp.escape(path)), ".ameba.yml excludes #{path}")
  end
end

# rumdl config (.rumdl.toml preferred)
rumdl = if root.join(".rumdl.toml").file?
  checker.pass(".rumdl.toml exists")
  ".rumdl.toml"
elsif root.join(".rumdl").file?
  checker.pass(".rumdl exists")
  ".rumdl"
else
  checker.fail(".rumdl.toml (or .rumdl) missing")
  nil
end
if rumdl
  checker.pattern(rumdl, /^\[global\]/, "rumdl has [global] section")
  checker.pattern(rumdl, /^exclude\s*=\s*\[/, "rumdl has exclude list")
  checker.pattern(rumdl, /"temp"/, "rumdl excludes temp")
  checker.pattern(rumdl, /"vendor"/, "rumdl excludes vendor")
end

# docs baseline
checker.dir?("docs")
%w[architecture.md development.md coding-guidelines.md testing.md pr-workflow.md].each do |doc|
  relative = "docs/#{doc}"
  if checker.file?(relative)
    checker.pattern(relative, /^#\s+.+$/, "docs/#{doc} has top-level heading")
  end
end

# .gitignore baseline
if checker.file?(".gitignore")
  checker.pattern(".gitignore", /(^|\/)\.crystal-cache\/?$|^\.crystal-cache\/$/, ".gitignore ignores .crystal-cache/")
  if checker.file_contains?(".gitignore", /^(\/)?docs\/$/)
    checker.fail(".gitignore must not ignore docs/ (required baseline docs must be committed)")
  else
    checker.pass(".gitignore does not ignore docs/")
  end
end

# README baseline elements
if checker.file?("README.md")
  checker.pattern("README.md", /Crystal\s+port\s+of\s+https?:\/\//i, "README includes 'Crystal port of <upstream-url>' attribution")
  checker.pattern("README.md", /https?:\/\/|github\.com/, "README contains source attribution URL")
  checker.pattern("README.md", /^##\s+Upstream README Highlights\s*$/i, "README includes 'Upstream README Highlights' section")
  checker.pattern("README.md", /submodule\s+README|upstream\s+README/i, "README references merged upstream/submodule README context")
end

# agent entrypoint: AGENTS.md (preferred) or CLAUDE.md
entrypoint = %w[AGENTS.md CLAUDE.md].find { |candidate| root.join(candidate).file? }
if entrypoint
  checker.pass("agent entrypoint exists (#{entrypoint})")
  checker.pattern(entrypoint, /\*\*How to resume:\*\*/i, "entrypoint has a 'How to resume' block")
  checker.pattern(entrypoint, /plans\/parity\.md/i, "entrypoint resume block points at plans/parity.md")
  checker.pattern(entrypoint, /source of truth|vendor\//i, "entrypoint names the source of truth")
  checker.pattern(entrypoint, /^##\s+Principles\s*$/i, "entrypoint has Principles section")
  checker.pattern(entrypoint, /^[#]{2,3}\s+Session continuity/i, "entrypoint has Session continuity section")
  checker.pattern(entrypoint, /definition of done/i, "entrypoint has Definition of done section")
  checker.pattern(entrypoint, /port:/, "entrypoint documents the 'port:' commit prefix")
  if checker.file_contains?(entrypoint, /\{\{[A-Z][A-Z0-9_]*\}\}/)
    checker.fail("entrypoint still contains unfilled {{PLACEHOLDER}} tokens")
  else
    checker.pass("entrypoint has no unfilled template placeholders")
  end
  marker = "<!-- crystal-forge: parity-workflow=porting-parity source=dsisnero/porting -->"
  if checker.file_contains?(entrypoint, /#{Regexp.escape(marker)}/)
    checker.pass("entrypoint carries the deterministic porting-parity marker")
  else
    checker.fail("entrypoint is missing the deterministic porting-parity marker")
  end
else
  checker.fail("agent entrypoint missing (AGENTS.md or CLAUDE.md)")
end

agents = root.join("AGENTS.md")
claude = root.join("CLAUDE.md")
if agents.file? && claude.file?
  if agents.symlink? || claude.symlink? || agents.read == claude.read
    checker.pass("AGENTS.md and CLAUDE.md are one file (symlink or identical)")
  else
    checker.fail("AGENTS.md and CLAUDE.md diverge; keep one file and symlink the other")
  end
end

# parity configuration / resume checklist
if checker.file?("porting.json")
  # present; the porting-parity gates validate its contents
else
  checker.fail("porting.json missing (Porting project configuration)")
end

resuming = "docs/resuming.md"
if checker.file?(resuming)
  checker.pattern(resuming, /^#\s+.+$/, "docs/resuming.md has top-level heading")
  checker.pattern(resuming, /where we are/i, "docs/resuming.md reads the 'Where we are' block")
  checker.pattern(resuming, /git status|git log/i, "docs/resuming.md checks the working tree")
end

# The roadmap is the small resume entrypoint, not the full feature history.
plan = root.join("plans/parity.md")
if plan.file?
  lines = plan.read.lines.count
  bytes = plan.size
  if lines <= 200 && bytes <= 16_000
    checker.pass("parity roadmap fits the live context budget (#{lines} lines, #{bytes} bytes)")
  else
    checker.fail("parity roadmap exceeds 200 lines / 16,000 bytes (#{lines} lines, #{bytes} bytes); preserve detail in linked pages")
  end
else
  checker.pass("no parity roadmap to size-check")
end

if checker.failures.zero?
  puts "Baseline verification passed."
  exit 0
end
puts "Baseline verification failed with #{checker.failures} issue(s)."
exit 1
