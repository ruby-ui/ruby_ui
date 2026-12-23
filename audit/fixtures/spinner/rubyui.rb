# frozen_string_literal: true

module ShadcnAuditFixtures
  # RubyUI side of audit/fixtures/spinner (strings in content.yml).
  class Spinner < Phlex::HTML
    include RubyUI

    def view_template
      div(class: "flex items-center gap-6", data: {audit_trigger: true}) do
        Spinner()
        Spinner(class: "size-6")
        Button(disabled: true) do
          Spinner(data: {icon: "inline-start"})
          plain "Submit"
        end
        Badge do
          Spinner(data: {icon: "inline-start"})
          plain "Syncing"
        end
      end
    end
  end
end
