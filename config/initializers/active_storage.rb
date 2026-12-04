# An uploaded file asks for the same session as every page, open and not waiting for the PIN (decision 114):
# Active Storage's own controllers, which serve every file, take the app's Authentication, and the app's routes it
# sends to (Active Storage is an engine of its own). The copies the proxy keeps for good (decision 98) become the
# browser's alone, so Thruster doesn't keep one to hand out without asking.
Rails.application.config.to_prepare do
  ActiveStorage::BaseController.include Rails.application.routes.url_helpers, Authentication

  [ ActiveStorage::Blobs::ProxyController, ActiveStorage::Representations::ProxyController ].each do |proxy|
    proxy.prepend(Module.new { private def http_cache_forever(public: false, &) = super(public: false, &) })
  end
end
