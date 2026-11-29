#!/usr/bin/env ruby

require "json"
require "shellwords"
require "pathname"

module PullRequestDescription
  ROOT = Pathname.new(__dir__).parent
  TEMPLATE_PATH = ROOT.join(".github/pull_request_template.md")
  OPTIONAL_SECTIONS = [ "Screenshots" ].freeze
  PLACEHOLDERS = [
    "Link the Linear issue when there is one",
    "The one thing a reviewer must not miss",
    "One line on what the change can reach.",
    "Each change, led in bold",
    "The runs, assertions and failures line.",
    "What was opened in the app, and where",
    "What the screen showed before",
    "What it shows now"
  ].freeze

  def self.required_sections(template = File.read(TEMPLATE_PATH))
    template.scan(/^## (.+)$/).flatten.reject { |title| OPTIONAL_SECTIONS.include?(title) }
  end

  def self.validate(body, template: File.read(TEMPLATE_PATH))
    headings = required_sections(template)
    errors = []

    headings.each do |heading|
      count = body.scan(/^## #{Regexp.escape(heading)}\s*$/).length
      errors << "missing `## #{heading}`" if count.zero?
      errors << "duplicate `## #{heading}`" if count > 1
    end

    sections = body.split(/^## /).drop(1).to_h do |section|
      title, content = section.split("\n", 2)
      [ title.strip, content.to_s ]
    end

    headings.each do |heading|
      content = sections[heading].to_s
      errors << "`## #{heading}` has no content" if content.strip.empty?
    end

    if sections["Stakes Level"] && sections["Stakes Level"].scan(/^- \[x\]/i).length != 1
      errors << "`## Stakes Level` must select exactly one level"
    end

    if sections["Confidence Level"] && sections["Confidence Level"].scan(/^- \[x\]/i).length != 1
      errors << "`## Confidence Level` must select exactly one level"
    end

    if sections["Description"] && !sections["Description"].match?(/^- \*\*.+?\*\*/m)
      errors << "`## Description` must contain a bold-led change bullet"
    end

    if (testing = sections["How has this been tested?"])
      [ "### Automated tests", "### Manual tests" ].each do |heading|
        errors << "testing section is missing `#{heading}`" unless testing.include?(heading)
      end
    end

    placeholder = PLACEHOLDERS.find { |text| body.include?(text) }
    errors << "template placeholder remains: `#{placeholder}`" if placeholder
    errors
  end

  def self.command_errors(command, cwd: Dir.pwd)
    tokens = Shellwords.split(command)
    errors = []

    tokens.each_with_index do |token, index|
      next unless File.basename(token) == "gh" && tokens[index + 1] == "pr"

      action = tokens[index + 2]
      next unless [ "create", "edit" ].include?(action)

      arguments = tokens[(index + 3)..]
      body_option = body_argument(arguments, cwd)
      next if action == "edit" && body_option == :not_provided

      body = body_option == :not_provided ? nil : body_option
      if body.nil?
        errors << "`gh pr create` needs a complete description from .github/pull_request_template.md"
      else
        errors.concat(validate(body))
      end
    end

    errors
  rescue ArgumentError => error
    [ "could not inspect the gh command: #{error.message}" ]
  end

  def self.body_argument(arguments, cwd)
    arguments.each_with_index do |argument, index|
      if argument == "--body"
        return arguments[index + 1]
      elsif argument.start_with?("--body=")
        return argument.delete_prefix("--body=")
      elsif argument == "--body-file"
        return read_body_file(arguments[index + 1], cwd)
      elsif argument.start_with?("--body-file=")
        return read_body_file(argument.delete_prefix("--body-file="), cwd)
      end
    end

    :not_provided
  end
  private_class_method :body_argument

  def self.read_body_file(path, cwd)
    return nil if path.nil? || path == "-"

    File.read(Pathname.new(path).absolute? ? path : File.join(cwd, path))
  rescue Errno::ENOENT, Errno::EACCES => error
    ""
  end
  private_class_method :read_body_file

  def self.run_hook(input = JSON.parse($stdin.read))
    tool_input = input.fetch("tool_input", {})
    command = tool_input["command"]
    return if command.nil?

    errors = command_errors(command, cwd: input["cwd"] || Dir.pwd)
    return if errors.empty?

    reason = "PR description rejected: #{errors.uniq.join('; ')}. Read .github/pull_request_template.md and pass the completed body with --body-file."
    puts JSON.generate(
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: reason
      }
    )
  end

  def self.run_event(event = JSON.parse(File.read(ENV.fetch("GITHUB_EVENT_PATH"))))
    body = event.dig("pull_request", "body").to_s
    errors = validate(body)
    if errors.empty?
      puts "Pull request description follows .github/pull_request_template.md."
    else
      warn "Pull request description does not follow .github/pull_request_template.md: #{errors.join('; ')}"
      exit 1
    end
  end
end

if $PROGRAM_NAME == __FILE__
  if ARGV == [ "--event" ]
    PullRequestDescription.run_event
  else
    PullRequestDescription.run_hook
  end
end
