# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

require "rubocop/rake_task"

RuboCop::RakeTask.new do |task|
  task.options << "--display-cop-names"
end

task default: %i[spec rubocop]

# Add documentation task
require "rdoc/task"

RDoc::Task.new do |rdoc|
  rdoc.rdoc_dir = "doc"
  rdoc.title = "BCS - Binary Canonical Serialization for Ruby"
  rdoc.rdoc_files.include("lib/**/*.rb", "README.md", "CHANGELOG.md")
  rdoc.options << "--main" << "README.md"
end