require_relative "lib/thecore_tcp_debug/version"

Gem::Specification.new do |spec|
  spec.name        = "thecore_tcp_debug"
  spec.version     = ThecoreTcpDebug::VERSION
  spec.authors     = ["Gabriele Tassoni"]
  spec.email       = ["gabrieletassoni@alchemic.it"]
  spec.homepage    = "https://github.com/gabrieletassoni/thecore_tcp_debug"
  spec.summary     = "RailsAdmin root action to ping a host or try a TCP port from the server."
  spec.description = "Thecore ATOM: the tcp_debug root action checks, from the server, whether a host answers a ping or accepts a TCP connection on a port."
  spec.license     = "MIT"

  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["source_code_uri"] = "https://github.com/gabrieletassoni/thecore_tcp_debug"

  spec.files = Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]

  spec.add_dependency "rails", ">= 8.1", "< 8.2"
  spec.add_dependency "net-ping", "~> 2.0"
  spec.add_dependency "thecore_ui_rails_admin", "~> 3.0"
end
