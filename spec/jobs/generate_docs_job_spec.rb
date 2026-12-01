require 'rails_helper'
require 'tmpdir'
require 'fileutils'

RSpec.describe GenerateDocsJob, type: :job do
  describe '#remove_escaping_symlinks' do
    let(:job) do
      described_class.new.tap do |j|
        j.library_version = double('LibraryVersion', source_path: root.to_s)
      end
    end

    around do |example|
      Dir.mktmpdir do |base|
        @base = Pathname.new(base)
        example.run
      end
    end

    let(:root) do
      path = @base.join('storage/repos/gems/p/poc-links2/1.0.0')
      FileUtils.mkdir_p(path)
      Pathname.new(File.realpath(path))
    end

    let(:secret) do
      path = @base.join('app/config/master.key')
      FileUtils.mkdir_p(path.dirname)
      path.write('SECRET')
      path
    end

    before { secret }

    it 'removes a symlink whose textual target stays inside but which resolves outside through an intermediate symlink' do
      # d1/.../d12/s -> "../"*11: textually and in reality inside the gem (d1).
      dir = root
      (1..12).each { |i| dir = dir.join("d#{i}").tap { |d| FileUtils.mkdir_p(d) } }
      File.symlink('../' * 11, dir.join('s'))

      # README.md -> d1/.../d12/s/ + "../"*m + <secret path from />.
      # Textually the ".." segments cancel folder names inside the gem, so an
      # expand_path check keeps the link; the kernel resolves s first, climbs
      # from d1 instead, and lands on the secret outside the gem.
      ups = root.each_filename.count + 1 # depth of root/d1, i.e. climbs to /
      tail = secret.to_s.sub(%r{\A/}, '')
      chain = (1..12).map { |i| "d#{i}" }.join('/') + '/s/' + '../' * ups + tail
      File.symlink(chain, root.join('README.md'))
      expect(File.realpath(root.join('README.md'))).to eq(secret.to_s)

      job.send(:remove_escaping_symlinks)

      expect(File.symlink?(root.join('README.md'))).to be(false)
      expect(secret.read).to eq('SECRET')
    end

    it 'removes a directly escaping symlink and a dangling symlink' do
      File.symlink(secret.to_s, root.join('EVIL.md'))
      File.symlink('nope/missing.txt', root.join('DANGLING.md'))

      job.send(:remove_escaping_symlinks)

      expect(File.symlink?(root.join('EVIL.md'))).to be(false)
      expect(File.symlink?(root.join('DANGLING.md'))).to be(false)
    end

    it 'keeps symlinks that genuinely resolve inside the gem' do
      FileUtils.mkdir_p(root.join('docs'))
      root.join('docs/guide.txt').write('guide')
      File.symlink('docs/guide.txt', root.join('GUIDE.md'))

      job.send(:remove_escaping_symlinks)

      expect(File.symlink?(root.join('GUIDE.md'))).to be(true)
      expect(root.join('GUIDE.md').read).to eq('guide')
    end
  end
end
