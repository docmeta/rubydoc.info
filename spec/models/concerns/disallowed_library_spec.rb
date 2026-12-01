require 'rails_helper'

RSpec.describe DisallowedLibrary do
  def gem_version(name)
    YARD::Server::LibraryVersion.new(name, '1.0.0', nil, :remote_gem)
  end

  describe '#disallowed?' do
    context 'for gems' do
      with_rubydoc_config(libraries: { disallowed_gems: [ 'chat', 'rails*', '*-evil', 'a.c' ] }) do
        it 'matches exact names' do
          expect(gem_version('chat')).to be_disallowed
        end

        it 'matches wildcards against the whole name' do
          expect(gem_version('rails')).to be_disallowed
          expect(gem_version('rails-ext')).to be_disallowed
          expect(gem_version('very-evil')).to be_disallowed
        end

        it 'does not match a pattern found only inside the name' do
          expect(gem_version('whatsapp-chat-parser')).not_to be_disallowed
          expect(gem_version('my-rails')).not_to be_disallowed
          expect(gem_version('evil-gem')).not_to be_disallowed
        end

        it 'treats regexp characters literally' do
          expect(gem_version('abc')).not_to be_disallowed
          expect(gem_version('a.c')).to be_disallowed
        end

        it 'agrees with Library.allowed_gem' do
          names = %w[chat whatsapp-chat-parser rails rails-ext my-rails very-evil evil-gem abc a.c]
          names.each { |name| create(:library, name: name, source: :remote_gem, versions: [ '1.0.0' ]) }

          allowed = Library.allowed_gem.map(&:name)
          expect(names.reject { |name| gem_version(name).disallowed? }).to match_array(allowed)
        end
      end
    end

    context 'for GitHub projects' do
      with_rubydoc_config(libraries: { disallowed_projects: [ 'owner/*' ] }) do
        it 'matches against the whole owner/name' do
          expect(YARD::Server::LibraryVersion.new('owner/proj', 'main', nil, :github)).to be_disallowed
          expect(YARD::Server::LibraryVersion.new('other/owner', 'main', nil, :github)).not_to be_disallowed
        end
      end
    end
  end
end
