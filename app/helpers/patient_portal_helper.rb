module PatientPortalHelper
  def clinic_navigation_link(label, path)
    active = path == "/patient" ? request.path == path : request.path.start_with?(path)
    link_to workspace_navigation_label(label), path, aria: { current: ("page" if active) }
  end
end
