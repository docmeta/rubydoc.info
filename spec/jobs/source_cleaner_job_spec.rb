require 'rails_helper'

RSpec.describe SourceCleanerJob, type: :job do
  let(:basepath) { Dir.mktmpdir }
  let(:library_version) do
    double('LibraryVersion', source_path: basepath, source: :remote_gem, name: 'hola-xuan', version: '0.1.0')
  end

  after { FileUtils.rm_rf(basepath) }

  def write(path, contents = "")
    full = File.join(basepath, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, contents)
  end

  it 'keeps the file named by --readme in .yardopts' do
    write('.yardopts', "--markup markdown\n--readme yardoc_frontpage.md\nlib/hola.rb\n")
    write('yardoc_frontpage.md', "# Welcome\n")
    write('README.md', "# Readme\n")
    write('lib/hola.rb', "class Hola; end\n")
    write('other.md', "# Other\n")

    subject.perform(library_version)

    expect(File).to exist(File.join(basepath, 'yardoc_frontpage.md'))
    expect(File).to exist(File.join(basepath, 'README.md'))
    expect(File).to exist(File.join(basepath, '.yardopts'))
    expect(File).not_to exist(File.join(basepath, 'other.md'))
    expect(File).not_to exist(File.join(basepath, 'lib/hola.rb'))
  end

  it 'keeps a readme given with the --main alias' do
    write('.yardopts', "--main docs/index.md\n")
    write('docs/index.md', "# Index\n")

    subject.perform(library_version)

    expect(File).to exist(File.join(basepath, 'docs/index.md'))
  end
end
