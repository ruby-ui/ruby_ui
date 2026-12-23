# frozen_string_literal: true

module RubyUI
  class DrawerFooter < Base
    def view_template(&)
      div(**attrs, &)
    end

    private

    def default_attrs
      {
        data: {slot: "drawer-footer"},
        class: "mt-auto flex shrink-0 flex-col gap-2 p-4 pt-0"
      }
    end
  end
end
