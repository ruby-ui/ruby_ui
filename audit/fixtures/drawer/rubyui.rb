# frozen_string_literal: true

module ShadcnAuditFixtures
  # RubyUI side of audit/fixtures/drawer (strings in content.yml).
  class Drawer < Phlex::HTML
    include RubyUI

    def view_template
      Drawer(show_swipe_handle: true) do
        DrawerTrigger do
          Button(variant: :outline, data: {audit_trigger: true}) { "Open drawer" }
        end
        DrawerContent do
          DrawerHeader do
            DrawerTitle { "Edit profile" }
            DrawerDescription { "Make changes to your profile here." }
          end
          DrawerMiddle do
            p { "Your name and email are shown on your public profile." }
          end
          DrawerFooter do
            Button(type: "submit") { "Save changes" }
            DrawerClose { Button(variant: :outline) { "Cancel" } }
          end
        end
      end
    end
  end
end
