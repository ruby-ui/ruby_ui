Rails.application.routes.draw do
  mount RubyUI::MCP::Engine => "/mcp"

  get "llms.txt", to: "site_files#llms", as: :llms_txt, format: false
  get "llms-full.txt", to: "site_files#llms_full", as: :llms_full_txt, format: false
  get "sitemap.xml", to: "site_files#sitemap", as: :sitemap_xml, format: false

  get "themes/:theme", to: "themes#show", as: :theme

  scope "docs" do
    # GETTING STARTED
    get "mcp", to: "docs#mcp", as: :docs_mcp
    get "introduction", to: "docs#introduction", as: :docs_introduction
    get "installation", to: "docs#installation", as: :docs_installation
    get "theming", to: "docs#theming", as: :docs_theming
    get "dark_mode", to: "docs#dark_mode", as: :docs_dark_mode
    get "customizing_components", to: "docs#customizing_components", as: :docs_customizing_components

    # INSTALLATION
    get "installation/rails_bundler", to: "docs#installation_rails_bundler", as: :docs_installation_rails_bundler
    get "installation/rails_importmaps", to: "docs#installation_rails_importmaps", as: :docs_installation_rails_importmaps

    # COMPONENTS
    get "components", to: "docs#components", as: :docs_components
    get "changelog", to: "docs#changelog", as: :docs_changelog
    get "accordion", to: "docs#accordion", as: :docs_accordion
    get "alert", to: "docs#alert_component", as: :docs_alert # alert is a reserved word for controller action
    get "alert_dialog", to: "docs#alert_dialog", as: :docs_alert_dialog
    get "aspect_ratio", to: "docs#aspect_ratio", as: :docs_aspect_ratio
    get "attachment", to: "docs#attachment", as: :docs_attachment
    get "avatar", to: "docs#avatar", as: :docs_avatar
    get "badge", to: "docs#badge", as: :docs_badge
    get "breadcrumb", to: "docs#breadcrumb", as: :docs_breadcrumb
    get "bubble", to: "docs#bubble", as: :docs_bubble
    get "button", to: "docs#button", as: :docs_button
    get "card", to: "docs#card", as: :docs_card
    get "carousel", to: "docs#carousel", as: :docs_carousel
    get "calendar", to: "docs#calendar", as: :docs_calendar
    get "chart", to: "docs#chart", as: :docs_chart
    get "checkbox", to: "docs#checkbox", as: :docs_checkbox
    get "checkbox_group", to: "docs#checkbox_group", as: :docs_checkbox_group
    get "clipboard", to: "docs#clipboard", as: :docs_clipboard
    get "codeblock", to: "docs#codeblock", as: :docs_codeblock
    get "collapsible", to: "docs#collapsible", as: :docs_collapsible
    get "combobox", to: "docs#combobox", as: :docs_combobox
    get "command", to: "docs#command", as: :docs_command
    get "context_menu", to: "docs#context_menu", as: :docs_context_menu
    get "date_picker", to: "docs#date_picker", as: :docs_date_picker
    get "dialog", to: "docs#dialog", as: :docs_dialog
    get "drawer", to: "docs#drawer", as: :docs_drawer
    get "dropdown_menu", to: "docs#dropdown_menu", as: :docs_dropdown_menu
    get "empty", to: "docs#empty", as: :docs_empty
    get "form", to: "docs#form", as: :docs_form
    get "hover_card", to: "docs#hover_card", as: :docs_hover_card
    get "input", to: "docs#input", as: :docs_input
    get "input_otp", to: "docs#input_otp", as: :docs_input_otp
    get "link", to: "docs#link", as: :docs_link
    get "masked_input", to: "docs#masked_input", as: :masked_input
    get "message", to: "docs#message", as: :docs_message
    get "message_scroller", to: "docs#message_scroller", as: :docs_message_scroller
    get "pagination", to: "docs#pagination", as: :docs_pagination
    get "popover", to: "docs#popover", as: :docs_popover
    get "progress", to: "docs#progress", as: :docs_progress
    get "radio_button", to: "docs#radio_button", as: :docs_radio_button
    get "native_select", to: "docs#native_select", as: :docs_native_select
    get "select", to: "docs#select", as: :docs_select
    get "separator", to: "docs#separator", as: :docs_separator
    get "sheet", to: "docs#sheet", as: :docs_sheet
    get "shortcut_key", to: "docs#shortcut_key", as: :docs_shortcut_key
    get "sidebar", to: "docs#sidebar", as: :docs_sidebar
    get "sidebar/example", to: "docs/sidebar#example", as: :docs_sidebar_example
    get "sidebar/inset", to: "docs/sidebar#inset_example", as: :docs_sidebar_inset
    get "skeleton", to: "docs#skeleton", as: :docs_skeleton
    get "spinner", to: "docs#spinner", as: :docs_spinner
    get "switch", to: "docs#switch", as: :docs_switch
    get "table", to: "docs#table", as: :docs_table
    get "tabs", to: "docs#tabs", as: :docs_tabs
    get "textarea", to: "docs#textarea", as: :docs_textarea
    get "theme_toggle", to: "docs#theme_toggle", as: :docs_theme_toggle
    get "toast", to: "docs#toast", as: :docs_toast
    post "toast_demo/default", to: "docs/toast_demo#default", as: :docs_toast_demo_default
    post "toast_demo/success", to: "docs/toast_demo#success", as: :docs_toast_demo_success
    post "toast_demo/error", to: "docs/toast_demo#error", as: :docs_toast_demo_error
    post "toast_demo/warning", to: "docs/toast_demo#warning", as: :docs_toast_demo_warning
    post "toast_demo/info", to: "docs/toast_demo#info", as: :docs_toast_demo_info
    post "toast_demo/with_action", to: "docs/toast_demo#with_action", as: :docs_toast_demo_with_action
    get "toggle", to: "docs#toggle", as: :docs_toggle
    get "toggle_group", to: "docs#toggle_group", as: :docs_toggle_group
    get "tooltip", to: "docs#tooltip", as: :docs_tooltip
    get "typography", to: "docs#typography", as: :docs_typography

    # DATA TABLE
    get "data_table", to: "docs#data_table", as: :docs_data_table
    get "data_table_demo", to: "docs/data_table_demo#index", as: :docs_data_table_demo
    post "data_table_demo/bulk_delete", to: "docs/data_table_demo#bulk_delete", as: :docs_data_table_demo_bulk_delete
    post "data_table_demo/bulk_export", to: "docs/data_table_demo#bulk_export", as: :docs_data_table_demo_bulk_export
  end

  match "/404", to: "errors#not_found", via: :all
  match "/500", to: "errors#internal_server_error", via: :all

  root "pages#home"
end
