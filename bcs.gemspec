# frozen_string_literal: true

require_relative "lib/bcs/version"

Gem::Specification.new do |spec|
  spec.name = "bcs"
  spec.version = Bcs::VERSION
  spec.authors = ["ShiningRay"]
  spec.email = ["9770+ShiningRay@users.noreply.github.com"]

  spec.summary = "Binary Canonical Serialization (BCS) for Ruby"
  spec.description = "A Ruby implementation of Binary Canonical Serialization (BCS) - a serialization format used in blockchain applications like Move language"
  spec.homepage = "https://github.com/ShiningRay/bcs-ruby"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 2.7.0"

  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/ShiningRay/bcs-ruby"
  spec.metadata["changelog_uri"] = "https://github.com/ShiningRay/bcs-ruby/blob/main/CHANGELOG.md"

  # Specify which files should be added to the gem when it is released.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (f == __FILE__) || f.match(%r{\A(?:(?:bin|test|spec|features)/|\.(?:git|travis|circleci)|appveyor)})
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Dependencies
  spec.add_dependency "base64", "~> 0.2"

  # Development dependencies
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "rubocop", "~> 1.21"
  spec.add_development_dependency "rubocop-rspec", "~> 2.0"
  spec.add_development_dependency "simplecov", "~> 0.21"

  # For more information and examples about making a new gem, check out our
  # guide at: https://bundler.io/guides/creating_gem.html
  spec.metadata["rubygems_mfa_required"] = "true"
end
