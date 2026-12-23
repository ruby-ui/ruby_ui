# frozen_string_literal: true

module RubyUI
  class DrawerTitle < Base
    def view_template(&)
      h2(**attrs, &)
    end

    private

    def default_attrs
      {
        data: {slot: "drawer-title", ruby_ui__drawer_target: "title"},
        class: "font-heading font-medium text-foreground"
      }
    end
  end
end
