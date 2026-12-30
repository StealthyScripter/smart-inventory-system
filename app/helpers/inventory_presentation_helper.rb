module InventoryPresentationHelper
  ICON_PATHS = {
    "store" => "M3 9h18l-2-5H5L3 9zm1 0v11h16V9M8 20v-6h8v6",
    "home" => "M3 10l9-7 9 7v10H3zM9 20v-7h6v7",
    "dash" => "M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z",
    "cart" => "M2 3h3l3 13h11l3-10H6M9 21h.01M18 21h.01",
    "box" => "M3 7l9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4M12 11v10",
    "receipt" => "M5 3h14v18l-3-2-4 2-4-2-3 2zM8 8h8M8 12h8",
    "users" => "M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM2 21v-3a7 7 0 0 1 14 0v3M17 4a4 4 0 0 1 0 8M18 15a5 5 0 0 1 4 5",
    "mail" => "M3 5h18v14H3zM3 5l9 8 9-8",
    "profile" => "M12 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21v-2a8 8 0 0 1 16 0v2",
    "chart" => "M3 3v18h18M7 17v-5M12 17V7M17 17V4",
    "search" => "M10 17a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM15 15l6 6",
    "pos" => "M3 4h18v13H3zM8 21h8M12 17v4",
    "logout" => "M10 4H4v16h6M10 12h11M17 8l4 4-4 4",
    "check" => "M4 12l5 5L20 6",
    "bell" => "M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9M10 21h4"
  }.freeze
  def inventory_icon(name)
    content_tag(:span, class: "icon", aria: { hidden: true }) do
      content_tag(:svg, viewBox: "0 0 24 24", fill: "none", stroke: "currentColor", "stroke-width": "1.7", "stroke-linecap": "round", "stroke-linejoin": "round") do
        tag.path(d: ICON_PATHS.fetch(name.to_s))
      end
    end
  end
end
