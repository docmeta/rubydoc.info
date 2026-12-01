# frozen_string_literal: true

# Monkey patch for YARD: in safe mode, a --template name containing a ".."
# path segment must be ignored.
#
# YARD's safe mode already ignores -p/--template-path, but the -t/--template
# name itself was never checked. Templates::Engine.find_template_paths joins
# the name onto each registered template path and File.cleanpath collapses
# the ".." segments, so a .yardopts line like:
#
#   -t ../../../../../../storage/repos/gems/<gem>/<version>/<template>
#
# walks out of every template path and into a folder the gem itself ships.
# Loading that template module_evals its setup.rb in this process, which is
# the same code execution -p is blocked for in safe mode.
#
# Every -t value flows through the template writer on
# YARD::CLI::YardocOptions: the CLI's -t handler assigns it there, and the
# server copies parsed .yardopts into LibraryOptions (a YardocOptions
# subclass) through the same writer. Guarding the writer therefore covers
# both, and in safe mode an offending value is ignored with a warning,
# keeping the previous (default) template. This mirrors the upstream YARD
# fix in yard-t-safe-mode.patch by @oz9un (Özgün Kültekin).
#
# This file is loaded explicitly from config/initializers/rubydoc.rb and is
# listed in the autoload ignore list in config/application.rb, since it
# patches YARD instead of defining an autoloadable constant.
module SafeModeTemplateGuard
  def template=(value)
    if YARD::Config.options[:safe_mode] && value.to_s.split(%r{[/\\]}).include?("..")
      YARD::Logger.instance.warn "Ignoring --template #{value}: '..' is not allowed in safe mode"
      return
    end

    super
  end
end

YARD::CLI::YardocOptions.prepend(SafeModeTemplateGuard)
