require "test_helper"
require_relative "../../script/validate_pr_description"

class ValidatePrDescriptionTest < ActiveSupport::TestCase
  def valid_description
    <<~MARKDOWN
      ## Issue

      [MAR-44](https://linear.app/marianoggf/issue/MAR-44)

      ## Stakes Level

      - [x] Medium — affects a feature but limited in scope

      This changes the checks every orgnotes pull request uses.

      ## Confidence Level

      - [x] High — well-understood area, good test coverage

      The existing template gives us the required sections.

      ## Description

      - **The template is checked before PR commands run**, so missing sections are rejected.

      ## How has this been tested?

      ### Automated tests

      - The validator test checks the required sections and rejects incomplete bodies.

      ### Manual tests

      - Not run: no browser-visible behavior changed.

      ## Dependencies

      None.
    MARKDOWN
  end

  test "accepts a filled template without the optional screenshots section" do
    assert_empty PullRequestDescription.validate(valid_description)
  end

  test "rejects missing sections, empty checkboxes and template placeholders" do
    description = valid_description.sub("## Dependencies\n\nNone.\n", "")
      .sub("- [x] Medium", "- [ ] Medium")
      .sub("The existing template gives us the required sections.", "One line on what the change can reach.")

    errors = PullRequestDescription.validate(description)

    assert_includes errors, "missing `## Dependencies`"
    assert_includes errors, "`## Stakes Level` must select exactly one level"
    assert errors.any? { |error| error.include?("template placeholder remains") }
  end

  test "rejects a command that creates a pull request without a description" do
    errors = PullRequestDescription.command_errors("gh pr create --draft --title \"MAR-44\"")

    assert_equal [ "`gh pr create` needs a complete description from .github/pull_request_template.md" ], errors
  end

  test "allows a body-less pull request edit that does not change its description" do
    assert_empty PullRequestDescription.command_errors("gh pr edit 44 --title \"Updated title\"")
  end
end
