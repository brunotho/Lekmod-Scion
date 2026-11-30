# Every belief of the current mod (the full game: patch 4) with its name, effect text and category, read from the
# Override files with the same helpers as the civ list. Beliefs without a category flag are not in the game.
require_relative "civs"

module Beliefs
  Belief = Struct.new(:type, :name, :text, :category, keyword_init: true)
  CATEGORIES = [["Pantheon", "Pantheons"], ["Founder", "Founder beliefs"], ["Follower", "Follower beliefs"],
                ["Enhancer", "Enhancer beliefs"], ["Reformation", "Reformation beliefs"]].freeze

  module_function

  def load(override_dir)
    data = Civs.strip_comments(File.read(File.join(override_dir, "CIV5Units.xml"), encoding: "UTF-8"))
    texts = Civs.load_texts(File.join(override_dir, "CIV5Units_Mongol.xml"))
    by_type = Civs.rows(data, "Beliefs").each_with_object({}) { |r, acc| acc[r["Type"]] = r if r["Type"] }
    by_type = Civs.apply_updates(data, "Beliefs", by_type)
    on = ->(v) { v == "true" || v == "1" }
    list = by_type.values.filter_map do |r|
      cat = CATEGORIES.find { |flag, _| on.(r[flag]) } or next
      name = texts[r["ShortDescription"]] || texts[r["Description"]]
      next unless name
      Belief.new(type: r["Type"], name: name.gsub(/\[[^\]]*\]/, "").strip, text: texts[r["Description"]], category: cat[1])
    end
    CATEGORIES.map { |_, heading| [heading, list.select { |b| b.category == heading }.sort_by(&:name)] }
  end
end
