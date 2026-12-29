module SuiteWebsitesHelper
  def suite_website_url(kind)
    product_url = { "property_software" => ENV["PROPERTY_APP_URL"], "patient_software" => ENV["PATIENT_APP_URL"] }[kind]
    return product_url if product_url.present?
    configuration = Rails.application.config.x.suite_websites
    host = configuration&.sites&.find { |_hostname, site| site["kind"] == kind }&.first
    if host
      "#{request.protocol}#{host}#{":#{request.port}" unless request.standard_port?}/"
    elsif ENV["SUITE_ROOT_DOMAIN"].present? && kind.in?(%w[property_software patient_software company])
      prefix = { "company" => "", "property_software" => "smartproperty.", "patient_software" => "smartpatient." }.fetch(kind)
      "#{request.protocol}#{prefix}#{ENV.fetch('SUITE_ROOT_DOMAIN')}#{":#{request.port}" unless request.standard_port?}/"
    else
      { "company" => "/company", "property_software" => "/apps/property", "patient_software" => "/apps/patient" }.fetch(kind)
    end
  end

  def suite_icon(name, size: 20)
    paths = { "home" => "<path d=\"M3 10 12 3l9 7v10h-6v-6H9v6H3z\"/>", "building" => "<rect x=\"4\" y=\"3\" width=\"16\" height=\"18\" rx=\"2\"/><path d=\"M8 7h2m4 0h2M8 11h2m4 0h2M8 15h2m4 0h2M10 21v-3h4v3\"/>", "person" => "<circle cx=\"12\" cy=\"8\" r=\"4\"/><path d=\"M4 21v-2a8 8 0 0 1 16 0v2\"/>", "people" => "<circle cx=\"9\" cy=\"8\" r=\"3\"/><path d=\"M2 21v-2a7 7 0 0 1 14 0v2M16 5a3 3 0 0 1 0 6m1 4a6 6 0 0 1 5 6\"/>", "calendar" => "<rect x=\"3\" y=\"5\" width=\"18\" height=\"16\" rx=\"2\"/><path d=\"M16 3v4M8 3v4M3 10h18m-12 5h6m-3-3v6\"/>", "queue" => "<path d=\"M4 6h16M4 12h16M4 18h16\"/><circle cx=\"3\" cy=\"6\" r=\"1\"/>", "chart" => "<path d=\"M3 3v18h18M6 15l5-5 4 3 6-8\"/>", "settings" => "<circle cx=\"12\" cy=\"12\" r=\"3\"/><path d=\"m12 2 2 3 3-1 3 3-1 3 3 2-3 2 1 3-3 3-3-1-2 3-2-3-3 1-3-3 1-3-3-2 3-2-1-3 3-3 3 1z\"/>", "help" => "<circle cx=\"12\" cy=\"12\" r=\"9\"/><path d=\"M9 9a3 3 0 0 1 6 0c0 2-3 2-3 4m0 4h.01\"/>", "logout" => "<path d=\"M10 3H4v18h6m4-5 5-4-5-4m5 4H8\"/>", "plus" => "<path d=\"M12 4v16M4 12h16\"/>", "door" => "<path d=\"M4 21h16M6 21V3h12v18m-3-9h.01\"/>", "wrench" => "<path d=\"M14 7a5 5 0 0 0-6-4l3 3-4 4-3-3a5 5 0 0 0 6 6l8 8 3-3-8-8z\"/>", "wallet" => "<rect x=\"3\" y=\"5\" width=\"18\" height=\"15\" rx=\"2\"/><path d=\"M21 10h-6v5h6m-4-2h.01\"/>", "file" => "<path d=\"M6 3h9l4 4v14H6zm9 0v5h4M9 12h7m-7 4h7\"/>", "heart" => "<path d=\"M3 7a5 5 0 0 1 9-1 5 5 0 0 1 9 1c0 5-9 12-9 12S3 12 3 7z\"/><path d=\"M3 12h5l2-3 3 6 2-3h6\"/>", "pill" => "<path d=\"M6 19a5 5 0 0 1-1-7l7-7a5 5 0 0 1 7 7l-7 7a5 5 0 0 1-6 0zM8 9l7 7\"/>", "lab" => "<path d=\"M9 3h6m-5 0v7L4 20h16l-6-10V3M7 15h10\"/>", "message" => "<rect x=\"3\" y=\"5\" width=\"18\" height=\"14\" rx=\"2\"/><path d=\"m3 7 9 7 9-7\"/>", "chev" => "<path d=\"m9 6 6 6-6 6\"/>", "check" => "<path d=\"m4 12 5 5L20 6\"/>", "search" => "<circle cx=\"10\" cy=\"10\" r=\"6\"/><path d=\"m15 15 6 6\"/>", "lock" => "<rect x=\"5\" y=\"10\" width=\"14\" height=\"11\" rx=\"2\"/><path d=\"M8 10V7a4 4 0 0 1 8 0v3\"/>", "cross" => "<path d=\"M9 3h6v6h6v6h-6v6H9v-6H3V9h6z\"/>" }
    content_tag(:svg, paths.fetch(name, paths.fetch("file")).html_safe, width: size, height: size, viewBox: "0 0 24 24", fill: "none", stroke: "currentColor", "stroke-width": "1.8", "stroke-linecap": "round", "stroke-linejoin": "round", "aria-hidden": "true")
  end

  def suite_brand(name, product)
    content_tag(:div, class: "market-brand") do
      content_tag(:span, suite_icon(product == "property" ? "building" : "cross", size: 23), class: "brandmark") + content_tag(:span, name)
    end
  end
end
