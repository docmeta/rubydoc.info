module DisallowedLibrary
  extend ActiveSupport::Concern

  def disallowed?
    disallowed_list.any? { |disallowed_name| wilcard_match?(name, disallowed_name) }
  end

  def disallowed_list
    []
  end

  # Matches the whole name, like the SQL LIKE pattern Library.allowed_gem and
  # Library.allowed_github build from the same list. A partial match here would
  # list a library on the site but never build its docs, leaving its page on
  # "being processed" forever.
  def wilcard_match?(name, disallowed_name)
    pattern = Regexp.escape(disallowed_name).gsub("\\*", ".*")
    Regexp.new("\\A#{pattern}\\z").match?(name)
  end
end
