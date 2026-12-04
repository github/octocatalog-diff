lib = File.expand_path('lib', __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require 'octocatalog-diff/version'

Gem::Specification.new do |spec|
  spec.name        = 'octocatalog-diff'
  spec.version     = OctocatalogDiff::VERSION
  spec.license     = 'MIT'
  spec.authors     = ['SysEleven GmbH', 'GitHub, Inc.', 'Kevin Paulisse']
  spec.email       = ['opensource@syseleven.de']
  spec.homepage    = 'https://github.com/syseleven/octocatalog-diff'
  spec.summary     = 'Compile OpenVox/Puppet catalogs from 2 branches, versions, etc., and compare them.'
  spec.description = <<~DESC
    Octocatalog-Diff assists with Puppet/OpenVox development and testing by enabling the
    user to compile 2 catalogs and compare them. It is possible to compare different
    branches, different versions, and different fact valuespec. This is intended to be run
    from a local development environment or in CI. This is the SysEleven fork, updated
    for OpenVox 8 and Ruby >= 3.2.
  DESC

  spec.metadata['homepage_uri']    = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri']   = spec.homepage

  spec.files = Dir.glob('doc/**/*.md') \
          + Dir.glob('lib/**/*') \
          + Dir.glob('scripts/**/*') \
          + %w[LICENSE README.md bin/octocatalog-diff]

  spec.require_paths = ['lib']
  spec.executables   = ['octocatalog-diff']
  spec.required_ruby_version = '>= 3.2'

  spec.add_dependency 'diffy',    '>= 3.4.4', '< 4'
  spec.add_dependency 'hashdiff', '>= 1.2.1', '< 2'
  spec.add_dependency 'httparty', '>= 0.24.3', '< 1'
  spec.add_dependency 'openvox',  '>= 8.34.0', '< 9'
  spec.add_dependency 'parallel', '>= 1.28', '< 3'
  spec.add_dependency 'rugged',   '>= 1.9.6', '< 2'
end
