require 'rails_helper'
require 'tmpdir'

RSpec.describe 'YARD safe mode --template guard (lib/yard/safe_mode_template_guard)' do
  let(:options) { YARD::CLI::YardocOptions.new.tap(&:reset_defaults) }

  around do |example|
    old_safe_mode = YARD::Config.options[:safe_mode]
    example.run
    YARD::Config.options[:safe_mode] = old_safe_mode
  end

  it 'is loaded and prepended to YARD::CLI::YardocOptions' do
    expect(YARD::CLI::YardocOptions.ancestors).to include(SafeModeTemplateGuard)
  end

  context 'when safe mode is on' do
    before { YARD::Config.options[:safe_mode] = true }

    it 'ignores a template value containing a .. segment, keeping the default' do
      expect(YARD::Logger.instance).to receive(:warn).with(/Ignoring --template/)
      options.template = :"../../storage/repos/gems/p/poc-tpl/1.0.0/README"
      expect(options.template).to eq(:default)
    end

    it 'ignores a .. segment separated by backslashes' do
      options.template = :"..\\..\\evil"
      expect(options.template).to eq(:default)
    end

    it 'still allows ordinary template names' do
      options.template = :default
      expect(options.template).to eq(:default)
    end

    it 'blocks -t with .. when a Yardoc CLI parses arguments' do
      allow(YARD::Logger.instance).to receive(:warn)
      Dir.mktmpdir do |dir|
        Dir.chdir(dir) do
          yardoc = YARD::CLI::Yardoc.new
          yardoc.parse_arguments('-t', '../../evil')
          expect(yardoc.options.template).to eq(:default)
        end
      end
    end
  end

  context 'when safe mode is off' do
    before { YARD::Config.options[:safe_mode] = false }

    it 'leaves template assignment unchanged' do
      options.template = :"../custom"
      expect(options.template).to eq(:"../custom")
    end
  end
end
