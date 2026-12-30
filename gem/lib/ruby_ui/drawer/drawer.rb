# frozen_string_literal: true

module RubyUI
  # A panel that slides in from an edge of the screen and can be swiped away.
  # Styled after shadcn's Drawer (Base UI + vega).
  #
  # The options reach DrawerContent, DrawerHeader and DrawerSwipeHandle through
  # the render context, as in Carousel, so their direction classes are plain
  # utilities a caller's class can override.
  class Drawer < Base
    SWIPE_DIRECTIONS = %i[down up left right].freeze
    MODALS = {true => "true", false => "false", :trap_focus => "trap-focus"}.freeze

    # snap_points: heights the drawer rests at. Up to 1 is a fraction of the
    # viewport, above 1 is pixels, and strings take px or rem. Vertical only.
    def initialize(
      open: false,
      swipe_direction: :down,
      show_swipe_handle: false,
      snap_points: nil,
      default_snap_point: nil,
      snap_to_sequential_points: false,
      modal: true,
      disable_pointer_dismissal: false,
      **attrs
    )
      @open = open
      @swipe_direction = swipe_direction.to_s.to_sym
      raise ArgumentError, "swipe_direction must be one of #{SWIPE_DIRECTIONS.join(", ")}" unless SWIPE_DIRECTIONS.include?(@swipe_direction)
      @modal = MODALS.key?(modal) ? modal : modal.to_s.tr("-", "_").to_sym
      raise ArgumentError, "modal must be true, false or :trap_focus" unless MODALS.key?(@modal)
      @show_swipe_handle = show_swipe_handle
      @snap_points = vertical? ? Array(snap_points) : []
      @default_snap_point = default_snap_point
      @snap_to_sequential_points = snap_to_sequential_points
      @disable_pointer_dismissal = disable_pointer_dismissal
      super(**attrs)
    end

    def view_template(&)
      previous = context[:ruby_ui_drawer]
      context[:ruby_ui_drawer] = {
        swipe_direction: @swipe_direction,
        show_swipe_handle: @show_swipe_handle,
        snap_points: @snap_points.any?,
        modal: @modal
      }
      div(**attrs, &)
    ensure
      context[:ruby_ui_drawer] = previous
    end

    private

    def vertical?
      %i[down up].include?(@swipe_direction)
    end

    # `contents` keeps the Stimulus wrapper out of layout, like shadcn's
    # element-less Root.
    def default_attrs
      {
        data: {
          slot: "drawer",
          controller: "ruby-ui--drawer",
          ruby_ui__drawer_open_value: @open.to_s,
          ruby_ui__drawer_swipe_direction_value: @swipe_direction,
          ruby_ui__drawer_modal_value: MODALS.fetch(@modal),
          ruby_ui__drawer_snap_points_value: @snap_points.to_json,
          ruby_ui__drawer_default_snap_index_value: @snap_points.index(@default_snap_point) || 0,
          ruby_ui__drawer_snap_to_sequential_points_value: @snap_to_sequential_points.to_s,
          ruby_ui__drawer_disable_pointer_dismissal_value: @disable_pointer_dismissal.to_s
        },
        class: "contents"
      }
    end
  end
end
