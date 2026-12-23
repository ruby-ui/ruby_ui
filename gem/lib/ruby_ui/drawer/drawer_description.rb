# frozen_string_literal: true

module RubyUI
  class DrawerDescription < Base
    def view_template(&)
      p(**attrs, &)
    end

    private

    def default_attrs
      {
        data: {slot: "drawer-description", ruby_ui__drawer_target: "description"},
        class: "text-sm text-balance text-muted-foreground"
      }
    end
  end
end
