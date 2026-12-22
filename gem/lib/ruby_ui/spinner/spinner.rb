# frozen_string_literal: true

module RubyUI
  # A loading indicator, styled after shadcn's Spinner (Base UI + vega).
  #
  # label: nil hides it from assistive technology, for a spinner inside a control
  # that already announces the state.
  class Spinner < Base
    # lucide loader-circle
    ICON_PATH = "M21 12a9 9 0 1 1-6.219-8.56"

    ICON_ATTRS = {
      xmlns: "http://www.w3.org/2000/svg",
      viewbox: "0 0 24 24",
      fill: "none",
      stroke: "currentColor",
      stroke_width: "2",
      stroke_linecap: "round",
      stroke_linejoin: "round"
    }.freeze

    def initialize(label: "Loading", **attrs)
      @label = label
      @own_label = attrs.key?(:aria_label) || attrs[:aria]&.key?(:label)
      @own_role = attrs.key?(:role)
      super(**attrs)
    end

    def view_template
      svg(**ICON_ATTRS, **attrs) do |s|
        s.path(d: ICON_PATH)
      end
    end

    private

    def default_attrs
      {
        **announcement_attrs,
        data: {slot: "spinner"},
        class: "size-4 animate-spin"
      }
    end

    def announcement_attrs
      return {aria: {hidden: "true"}} if @label.to_s.strip.empty?

      # mix would join the caller's values to these ("Loading Saving").
      defaults = {}
      defaults[:role] = "status" unless @own_role
      defaults[:aria] = {label: @label} unless @own_label
      defaults
    end
  end
end
