#!/usr/bin/env ruby
# Builds the Scion website into website/_site (plain HTML, CSS and JS for GitHub Pages).
#
#   ruby website/build.rb                       public build: released versions only
#   ruby website/build.rb --preview             also shows the UNRELEASED block (local preview)
#   ruby website/build.rb --map PATH/CHANGELOG.txt   map changelog file (default: map/CHANGELOG.txt)
#   ruby website/build.rb --out DIR             output folder (default: website/_site)
#
# Preview locally: python -m http.server -d website/_site 8000, then open http://localhost:8000
require "cgi"
require "digest"
require "erb"
require "fileutils"
require "json"
require "optparse"
require_relative "lib/changelog"
require_relative "lib/civs"
require_relative "lib/game_text"
require_relative "lib/loose_list"
require_relative "lib/policy_trees"
require_relative "lib/wonder_tiers"
require_relative "gen_civilopedia"
require_relative "lib/game_refs"
require_relative "lib/patches"
require_relative "lib/beliefs"

ROOT = File.expand_path("..", __dir__)
SITE = File.expand_path(__dir__)

options = { preview: false, out: File.join(SITE, "_site"), map: File.join(ROOT, "map", "CHANGELOG.txt") }
OptionParser.new do |o|
  o.on("--preview") { options[:preview] = true }
  o.on("--out DIR") { |v| options[:out] = File.expand_path(v) }
  o.on("--map FILE") { |v| options[:map] = File.expand_path(v) }
end.parse!

module Helpers
  MOD_RELEASES = "https://github.com/brunotho/Lekmod-Scion/releases/latest".freeze
  # header: the main pages in the middle, the rest behind the arrow menu on the right (user, 2026-11-30)
  PAGES = [
    ["index.html", "Changelog"],
    ["install.html", "Installation"],
    ["civilopedia.html", "Civilopedia"],
  ].freeze
  MORE_PAGES = [
    ["report.html", "Report a Bug"],
    ["credits.html", "Credits"],
    ["history.html", "History"],
  ].freeze
  # Web3Forms access key of the bug report form (report.html; it e-mails the reports). Public by design: it can only
  # send to the address it was made for.
  WEB3FORMS_KEY = "1b66773d-0194-42ef-8643-218ff9ea269f".freeze

  # Sections whose cards are listed one by one in the contents column, without sub-headings in the page
  # (user, 2026-11-30: World Congress)
  TOC_CARDS = ["world congress"].freeze
  SMALL_WORDS = %w[a an and as at but by for in of on or the to vs].freeze

  def card_anchor(card)
    slug("card " + card.name)
  end

  # "WORLD CONGRESS: NEW PROPOSALS" in World Congress -> "New Proposals"
  def card_toc_label(card, group)
    name = card.name.sub(/\s*\(NEW\)\s*\z/, "")
    name = name.sub(/\A#{Regexp.escape(group)}\s*:?\s*/i, "") unless name.casecmp?(group)
    name = name.empty? ? card.name : name
    name.downcase.split(/(\s+|-)/).each_with_index.map { |w, i| i.zero? || !SMALL_WORDS.include?(w) ? w.sub(/\A[a-z]/, &:upcase) : w }.join
  end

  # an asset's URL with a version tag from its content, so browsers load a changed file instead of a cached one
  def asset(path)
    file = File.join(SITE, path)
    File.exist?(file) ? "#{path}?v=#{Digest::MD5.file(file).hexdigest[0, 8]}" : path
  end

  def h(text)
    CGI.escapeHTML(text.to_s)
  end

  def tag_label(tag)
    return "UI" if tag.to_s == "ui"
    tag.to_s.gsub(/[a-z]+/) { |w| w == "and" ? w : w.capitalize }
  end

  # Small policy tree like the game's: opener on top, the policies on their grid (GridX 1-5, GridY) with
  # prerequisite lines, finisher at the bottom. Ideologies: tenets by level. Hover/focus shows the policy's
  # current text in the panel below (site.js); without JavaScript the title attribute has it.
  PT_COL = 58
  PT_ROW = 56
  PT_W = 56
  PT_BREAKS = %w[Adminis-tration Confed-eracy Entre-preneurship Infra-structure Mercan-tilism Protec-tionism
                 Represen-tation Scholas-ticism Revolu-tion Reforma-tion Sover-eignty Profes-sional Flourish-ing
                 Meritoc-racy Aristoc-racy Citizen-ship Secular-ism].to_h { |w| [w.delete("-"), w.sub("-", "­")] }.freeze
  PT_H = 44

  def policy_tree_html(tree)
    nodes = []
    if tree.ideology
      body = tree.nodes.group_by(&:level).sort.map do |level, list|
        chips = list.sort_by(&:name).map { |n| policy_node(n, nil) }.join
        %(<div class="ptier"><span class="ptier-label">Tier #{level}</span><div class="ptier-nodes">#{chips}</div></div>)
      end.join
      return %(<aside class="ptree ideology" aria-label="#{h tree.name} tenets">#{body}#{ptree_panel}</aside>)
    end
    rows = tree.nodes.map(&:y).max.to_i
    width = PT_COL * 5
    height = PT_ROW * rows
    pos = tree.nodes.to_h { |n| [n.type, [(n.x - 1) * PT_COL + (PT_COL - PT_W) / 2, (n.y - 1) * PT_ROW]] }
    lines = tree.links.filter_map do |a, b|
      next unless pos[a] && pos[b]
      ax, ay = pos[a]
      bx, by = pos[b]
      %(<line x1="#{ax + PT_W / 2}" y1="#{ay + PT_H}" x2="#{bx + PT_W / 2}" y2="#{by}"/>)
    end.join
    tree.nodes.each { |n| nodes << policy_node(n, pos[n.type]) }
    opener = tree.opener ? policy_node(tree.opener, nil, "pbar") : ""
    finisher = tree.finisher ? policy_node(tree.finisher, nil, "pbar", "Completing #{tree.name}") : ""
    %(<aside class="ptree" aria-label="#{h tree.name} policy tree">#{opener}) +
      %(<div class="pgrid" style="width:#{width}px;height:#{height}px"><svg width="#{width}" height="#{height}" aria-hidden="true">#{lines}</svg>#{nodes.join}</div>) +
      %(#{finisher}#{ptree_panel}</aside>)
  end

  def policy_node(node, pos, cls = "pnode", label = nil)
    style = pos ? %( style="left:#{pos[0]}px;top:#{pos[1]}px;width:#{PT_W}px;height:#{PT_H}px") : ""
    tip = node.help ? GameText.to_html(node.help) : ""
    plain = node.help ? CGI.unescapeHTML(tip.gsub("<br>", "\n").gsub(/<[^>]+>/, "")) : ""
    # Long words get a soft hyphen at a syllable, so they break cleanly in the small boxes.
    text = (label || node.name).split(" ").map { |w| PT_BREAKS.fetch(w, w) }.join(" ")
    %(<button type="button" class="#{cls}"#{style} data-help="#{h tip}" title="#{h plain}">#{h text}</button>)
  end

  # A policy's text without its own name on the first line (the page shows the name as the heading)
  def policy_body(text)
    text.to_s.sub(/\A\[COLOR_POSITIVE_TEXT\][^\[]*\[ENDCOLOR\](\[NEWLINE\])+/, "").sub(/\A(Adopting|Completing)[^\[]*:(\[NEWLINE\])+/, "")
  end

  def ptree_panel
    %(<div class="ptree-panel" aria-live="polite">Hover a policy to read it.</div>)
  end

  def slug(text)
    text.to_s.downcase.gsub(/[^a-z0-9]+/, "-").gsub(/\A-|-\z/, "")
  end

  # "(see Card Name)" / "(see Card Name under Section)" in a card line: the name becomes a link to that card, which site.js
  # shows in a small floating card on hover or tap (user, 2026-12-20: short cross-references like Locked Great Work Slots).
  # targets: lower-case card name -> [anchor, page file]; a target on another page is a plain link there.
  SEE_REF = /\(see ([^()<>]+?)((?: under [^()<>]+)?)\)/
  def link_see_refs(html, targets, page_file, unmatched)
    # text between tags only (search attributes hold the same words)
    html.split(/(<[^>]*>)/).map { |part| part.start_with?("<") ? part : link_see_refs_text(part, targets, page_file, unmatched) }.join
  end

  def link_see_refs_text(html, targets, page_file, unmatched)
    html.gsub(/ ?#{SEE_REF}/) do
      name, rest = Regexp.last_match(1), Regexp.last_match(2)
      anchor, file = targets[CGI.unescapeHTML(name).downcase]
      if anchor.nil?
        unmatched << name
        next Regexp.last_match(0)
      end
      # the History page holds every card itself
      href = (file.nil? || file == page_file || page_file == "history.html") ? "##{anchor}" : "#{file}##{anchor}"
      # one small info icon for "more about this" (card links and notes alike, user 2026-12-21); the card's name
      # is its label for screen readers and shows as the floating card's title
      label = CGI.escapeHTML(CGI.unescapeHTML(name + rest))
      %(<a class="xref info" href="#{href}" data-card="#{anchor}" aria-label="#{label}"><span aria-hidden="true">i</span></a>)
    end
  end

  # sub-items of a changelog line; "Hover: text" items are explanations behind a small "details" link
  # that opens them in a floating box, so the line itself stays the plain description (user, 2026-12-21)
  def note_icons_html(items)
    (items || []).select { |it| it.start_with?("Hover: ") }.map do |n|
      %(<button type="button" class="xref info" data-note="#{CGI.escapeHTML(GameText.line_html(n.sub("Hover: ", "")))}" aria-label="More about this"><span aria-hidden="true">i</span></button>)
    end.join
  end

  def sub_items_html(items)
    rest = (items || []).reject { |it| it.start_with?("Hover: ") }
    rest.empty? ? "" : %(<ul class="sub">#{rest.map { |it| "<li>#{GameText.line_html(it)}</li>" }.join}</ul>)
  end

  def render(name, locals = {})
    path = File.join(SITE, "templates", "#{name}.html.erb")
    b = binding
    locals.each { |k, v| b.local_variable_set(k, v) }
    ERB.new(File.read(path, encoding: "UTF-8"), trim_mode: "-").result(b)
  end
end
include Helpers

def write_page(out, file, title, body, page_class: "", nav: file, searchable: false)
  html = render("layout", title: title, body: body, current_page: nav, page_class: page_class, searchable: searchable)
  File.write(File.join(out, file), html, encoding: "UTF-8")
end

out = options[:out]
FileUtils.rm_rf(out)
FileUtils.mkdir_p(out)
FileUtils.cp_r(File.join(SITE, "assets"), out)
File.write(File.join(out, ".nojekyll"), "")

# Mod changelog (home)
doc = Changelog.parse(File.read(File.join(ROOT, "changelog.txt"), encoding: "UTF-8"))
releases = doc.public_releases(include_unreleased: options[:preview])
cards = doc.cards(include_unreleased: options[:preview])
# "- New: TYPE" / "- Reworked: TYPE": the item's name and in-game text (frozen text of a release first, else the current one)
# (texts as the card's own patch ships them)
refs_by_patch = Hash.new { |h, p| h[p] = GameRefs.load(File.join(ROOT, "LEKMOD", "Override"), patch: p) }
cards.each do |card|
  game_refs = refs_by_patch[card.patch || 4]
  card.entries.each do |entry|
    entry.lines.each do |line|
      next unless Changelog::REF_KINDS.include?(line[:kind])
      ref = game_refs[GameRefs.key_for(Changelog.ref_word(line[:text]), card.key)]
      warn "changelog: unknown type #{line[:text].inspect} in #{card.name}" unless ref
      line[:ref_name] = ref ? ref.name : line[:text]
      line[:ref_role] = ref&.role
      line[:ref_text] = line[:frozen] || (ref && ref.text)
      # policy texts open with their own name, which the line already shows
      line[:ref_text] = line[:ref_text]&.sub(/\A(?:\[COLOR_[A-Z_]+\])?#{Regexp.escape(line[:ref_name])}s?(?:\[ENDCOLOR\])?:?\s*\[NEWLINE\]/i, "")
    end
  end
end
order = doc.tag_order
wonder_tiers = WonderTiers.load(File.join(ROOT, "LEKMOD", "Override"))
# Sections with a fixed card order (matched by card name), optionally split into headed subsections.
# Cards not listed follow alphabetically, wonders after the other cards in the order they become available
# (WonderTiers; "Other" when the section has headings); "Weight: minor" cards always
# come last under "Minor changes". The big reworks read rules first, wonders late (user, 2026-10-18).
POLICY_LATER_TENETS = {}.freeze
SECTION_LAYOUT = {
  "world congress" => [
    [nil, ["WORLD CONGRESS: NEW PROPOSALS", "WORLD CONGRESS: CHANGED PROPOSALS", "WORLD CONGRESS SESSIONS",
           "WORLD CONGRESS DELEGATES"]],
  ],
  "tourism" => [
    ["The rules", ["GREAT WORKS", "TOURISM AND INFLUENCE", "VICTORY: CAPITALS AND INFLUENCE"]],
    ["Where Great Works and Tourism come from", ["GREAT WRITER, ARTIST AND MUSICIAN", "GREAT WORK BUILDINGS",
                                                "NATIONAL EPIC", "CULTURAL CITY-STATES: ONE GREAT WORK",
                                                "TOURISM WONDERS", "LOCKED GREAT WORK SLOTS"]],
    ["Policies and ideologies", ["TOURISM IN POLICIES AND IDEOLOGIES"]],
  ],
  # Split by the game data (2026-10-18): pickable = CannotBeChosen 0 and some unit combat may take it.
  "promotions" => [
    ["Pickable", ["AMPHIBIOUS LINE", "ENVELOPMENT", "EXPANDED ZOC", "MOUNTAINEERING", "WOODSMAN",
                                 "AMBUSH FORMATION", "MOBILITY", "HEAL INSTANTLY", "COASTAL RAIDER LINE",
                                 "BOARDING PARTY LINE", "ARMOR PLATING LINE", "SAMBUCA", "SUPPLY SHIP", "REPAIR CREW",
                                 "BUNKER BUSTING", "CARPET BOMBING", "AIR AND NAVAL PROMOTION NAMES", "SORTIE"]],
    ["Granted", 
     ["DISCIPLINE", "FEAR AURA", "ZEALOT", "ALTITUDE TRAINING", "ALTITUDE TRAINING FOR CIVILIANS", "SHIP PROMOTIONS", "SITTING DUCKS", "MARAUDER",
      "IAIJUTSU", "HATAMOTO", "ONE GOOD EYE", "STARGAZING", "FAST SWIMMER", "SKYRANGER / EXTENDED PARADROP",
      "GLUTTON", "EMBARKATION WITH DEFENSE", "SPEAR THROW", "LONG RANGE", "WAR ALTAR"]],
  ],
  # ships in the order of the upgrade lines, the overview first (user, 2026-12-21)
  "units" => [[nil, ["NAVAL REWORK", "ROWBOAT", "GALLEY", "QUINQUEREME", "CARAVEL", "PRIVATEER", "FRIGATE",
                     "SHIP OF THE LINE", "DREADNOUGHT", "BATTLESHIP", "MISSILE CRUISER", "SUBMARINE AND NUCLEAR SUBMARINE"]]],
  "tiles and resources" => [
    [nil, ["STRATEGIC RESOURCES: OVERVIEW"]],
  ],
  # Game mechanics (user, 2026-11-26): puppets and the city count are read together, first in the section.
  "game mechanics" => [
    [nil, ["PUPPET CITIES (CITY FOCUS)", "CITY COUNT AND RESEARCH COSTS"]],
  ],
  # Espionage: the rules first (its wonders are in "world wonders", user 2026-10-24).
  "espionage" => [
    [nil, ["SPIES AND DIPLOMATS"]],
  ],
  # World wonders (user, 2026-10-24): every world wonder's changes, one card each, the rule first; the rest by
  # availability. The Tourism section copies their Great Work lines (TOURISM WONDERS, a Collects card).
  "world wonders" => [
    [nil, ["SAME-TURN WONDERS"]],
  ],
  # one sub-heading per policy tree in game order, the rule cards under "Other" (user, 2026-11-30)
  # a tenet that comes with a later patch than its tree has its own card, under the tree's heading (user, 2026-12-12)
  "policies" => %w[TRADITION LIBERTY HONOR PIETY PATRONAGE AESTHETICS COMMERCE EXPANSIONISM RATIONALISM
                   AUTOCRACY FREEDOM ORDER].map { |n| [n.capitalize, [n] + POLICY_LATER_TENETS.fetch(n, [])] },
  # City-States (user, 2026-10-28): the new concept first (its rules, then the eight City-States: auctions first),
  # then what changed per City-State type, then the rest.
  "city-states" => [
    ["City-States with unique abilities", ["CITY-STATES WITH UNIQUE ABILITIES", "CITY-STATE AUCTIONS", "ST. PETERSBURG", "SHANGHAI", "SPARTA",
                                           "CAMBRIDGE", "BERLIN", "BAIKONUR", "FLORENCE", "LÜBECK"]],
    ["City-State types", ["SCIENTIFIC CITY-STATES", "CITY-STATE BONUSES PER ERA (MARITIME / CULTURED / RELIGIOUS)", "MARITIME CITY-STATES",
                          "MARITIME CITY-STATE FOOD", "MERCANTILE CITY-STATES", "MERCANTILE CITY-STATE LUXURIES",
                          "MILITARISTIC CITY-STATES", "MILITARISTIC CITY-STATES: UNIQUE UNIT ON CAPTURE"]],
  ],
}.freeze
# Sections whose cards name their own block with a "Subsection:" line, in this order (alphabetical inside).
SUBSECTION_ORDER = {
  "religion" => ["Pantheons", "Founder beliefs", "Follower beliefs", "Enhancer beliefs", "Reformation beliefs"],
  "buildings" => ["Buildings", "Wonders and projects"],
}.freeze
Block = Struct.new(:heading, :minor, :cards)
# Per patch page: a section moved behind another one (section => the section it follows). Patch 3's policy cards are a
# small side topic, not the patch's main subject (user, 2026-12-13).
PATCH_SECTION_AFTER = { 3 => { "policies" => "units" } }.freeze
build_groups = lambda do |card_list|
groups = card_list.group_by(&:group).sort_by { |g, _| [order.index(g) || order.size, g.to_s] }
groups = groups.map do |g, list|
  layout = SECTION_LAYOUT.fetch(g, [])
  if SUBSECTION_ORDER.key?(g)
    (list.map(&:subsection).compact.uniq - SUBSECTION_ORDER[g]).each { |s| warn "unknown subsection #{s.inspect} in #{g}" }
    layout = SUBSECTION_ORDER[g].map do |heading|
      [heading, list.select { |c| c.subsection == heading }.sort_by { |c| WonderTiers.sort_key(c, wonder_tiers) }.map(&:name)]
    end
  end
  # A listed card stays in its block even when minor (after the block's major cards).
  blocks = layout.map do |heading, names|
    Block.new(heading, false, names.filter_map { |n| list.find { |c| c.name == n } }.sort_by.with_index { |c, i| [c.minor ? 1 : 0, i] })
  end
  listed = layout.flat_map(&:last)
  (listed - cards.map(&:name)).each { |n| warn "SECTION_LAYOUT: no card named #{n.inspect} in #{g}" }
  major, minor = list.reject { |c| listed.include?(c.name) }.partition { |c| !c.minor }
  blocks << Block.new(layout.any?(&:first) ? "Other" : nil, false, major.sort_by { |c| WonderTiers.sort_key(c, wonder_tiers) })
  blocks << Block.new("Minor changes", true, minor.sort_by { |c| WonderTiers.sort_key(c, wonder_tiers) })
  blocks = blocks.reject { |b| b.cards.empty? }
  # unheaded blocks (a fixed order without heading, the unlisted cards) are one block
  merged = []
  blocks.each do |b|
    prev = merged.find { |m| !m.minor && m.heading.nil? }
    if !b.minor && b.heading.nil? && prev then prev.cards.concat(b.cards) else merged << b end
  end
  # user, 2026-11-30: a section with one block has no sub-heading; with several, every card sits under one
  # ("Main changes" for the rest when its siblings are only the minor ones, else "Other")
  if merged.size == 1
    # a named group (Pantheons, a policy tree) keeps its name even alone (user, 2026-11-30); "Other" doesn't
    # ... unless it only repeats the section's name (user, 2026-12-01: a lone "Buildings" under Buildings)
    merged[0].heading = nil if [nil, "Other"].include?(merged[0].heading) || merged[0].heading.to_s.casecmp?(g.to_s)
  else
    majors = merged.reject(&:minor)
    if majors.size == 1 && [nil, "Other"].include?(majors[0].heading)
      majors[0].heading = "Main changes"
    else
      majors.each { |b| b.heading ||= "Other" }
    end
  end
  [g, merged]
end
groups
end
map_text = File.exist?(options[:map]) ? File.read(options[:map], encoding: "UTF-8") : nil
warn "map changelog not found: #{options[:map]}" unless map_text
patches = Patches.load(File.join(SITE, "data", "patches.txt"))
default_patch = Patches.default(patches)
policy_trees_by_name = PolicyTrees.load(File.join(ROOT, "LEKMOD", "Override"))
# A patch page's trees leave out the policies a later patch adds (a whole-type line in patches/layer<N>*.txt);
# their texts stay the full game's.
later_policies = lambda do |p|
  ((p + 1)..4).flat_map { |n| Dir[File.join(ROOT, "patches", "layer#{n}*.txt")] }
              .flat_map { |f| File.readlines(f, encoding: "UTF-8").map(&:strip) }
              .grep(/\APOLICY_[A-Z0-9_]+\z/)
end
policy_trees_for = lambda do |p|
  gone = later_policies.(p)
  return policy_trees_by_name if gone.empty?
  policy_trees_by_name.transform_values do |t|
    t.dup.tap do |c|
      c.nodes = t.nodes.reject { |n| gone.include?(n.type) }
      c.links = t.links.reject { |a, b| gone.include?(a) || gone.include?(b) }
    end
  end
end
(cards.map(&:patch).uniq - patches.map(&:number)).each { |n| warn "changelog: cards with Patch #{n.inspect} but no such patch in data/patches.txt" }
# one changelog page per topic patch (user, 2026-11-30); the map ships with patch 1
# cross-reference targets for link_see_refs: every card by name, on its patch's page
see_targets = {}
cards.each do |c|
  page = patches.find { |p| p.number == c.patch }
  see_targets[c.name.downcase] ||= [card_anchor(c), page&.file]
end
see_unmatched = []
patches.each do |patch|
  # the "Minor changes" split only on patch 1's page; later patches have too few cards for it (user, 2026-12-07)
  patch_cards = cards.select { |c| c.patch == patch.number }
  patch_cards = patch_cards.map { |c| c.minor ? c.dup.tap { |d| d.minor = false } : c } if patch.number > 1
  groups = build_groups.(patch_cards)
  (PATCH_SECTION_AFTER[patch.number] || {}).each do |moved, after|
    item = groups.find { |g, _| g == moved }
    anchor = groups.index { |g, _| g == after }
    next unless item && anchor
    groups.delete(item)
    groups.insert(groups.index { |g, _| g == after } + 1, item)
  end
  map_html = patch.number == 1 && map_text ? LooseList.to_html(map_text) : nil
  page = render("patch", patch: patch, patches: patches, groups: groups, policy_trees: policy_trees_for.(patch.number),
                         map_html: map_html, map_search: (map_text || "").downcase)
  page = link_see_refs(page, see_targets, patch.file, see_unmatched)
  files = [patch.file]
  files << "index.html" if patch == default_patch
  files.each do |f|
    write_page(out, f, "#{patch.label} changelog", page, page_class: "with-sidebar", nav: "index.html", searchable: true)
  end
end

civs = Civs.load(File.join(ROOT, "LEKMOD", "Override"))
policy_trees = policy_trees_by_name.values.reject { |t| t.nodes.empty? }
beliefs = Beliefs.load(File.join(ROOT, "LEKMOD", "Override"))
# one Civilopedia page, for the current download (user, 2026-12-12: no patch selector; was one page per patch):
# patch 4 = the full game, read live; patches 1-3 from the snapshots of website/gen_civilopedia.rb
pedia_hash = (CivilopediaSnapshots.input_hash rescue nil) # nil on GitHub, where the layers aren't checked out
[default_patch].each do |patch|
  data = if patch.number >= 4
           { trees: policy_trees, civs: civs, beliefs: beliefs }
         else
           snap = CivilopediaSnapshots.load(patch.number)
           if snap.nil?
             warn "no Civilopedia snapshot for patch #{patch.number} (run ruby website/gen_civilopedia.rb); showing the full game"
             { trees: policy_trees, civs: civs, beliefs: beliefs }
           else
             warn "Civilopedia snapshot for patch #{patch.number} is stale (run ruby website/gen_civilopedia.rb)" if pedia_hash && CivilopediaSnapshots.stale?(snap, pedia_hash)
             snap
           end
         end
  page = render("civilopedia", trees: data[:trees], civs: data[:civs], beliefs: data[:beliefs], patch: patch, patches: patches)
  write_page(out, "civilopedia.html", "Civilopedia", page, page_class: "with-sidebar", nav: "civilopedia.html", searchable: true)
end
# History (user, 2026-11-30): every card, with the old version-to-version comparison, topic filters and search
all_tags = order.select { |t| cards.any? { |c| c.tags.include?(t) } }
versions = [["0", "LEKMOD v35.4 (fork point)"]] + releases.map { |r| [r.index.to_s, r.title] }
write_page(out, "history.html", "History",
           link_see_refs(render("history", groups: build_groups.(cards), all_tags: all_tags, versions: versions, policy_trees: policy_trees_by_name,
                  previous: patches.select { |p| p.released? && !p.previous.to_s.empty? }.max_by(&:number)), see_targets, "history.html", see_unmatched),
           page_class: "with-sidebar")
see_unmatched.uniq.each { |n| warn "changelog: \"(see #{n})\" names no card" }
write_page(out, "install.html", "Installation", render("install"))
write_page(out, "credits.html", "Credits", render("credits"))
# bug reports and feedback (New Specs 28, user 2026-12-12); the in-game Civilopedia opens this page too
write_page(out, "report.html", "Report a Bug", render("report", web3forms_key: Helpers::WEB3FORMS_KEY, version: default_patch.version.to_s))
# old pages (links in chats and forums) lead to their new place
{ "civs.html" => "civilopedia.html#civilizations", "policies.html" => "civilopedia.html#policies",
  "map.html" => "patch-1.html#map" }.each do |file, target|
  File.write(File.join(out, file), %(<!doctype html><meta charset="utf-8"><meta http-equiv="refresh" content="0; url=#{target}">) +
                                   %(<link rel="canonical" href="#{target}"><a href="#{target}">This page moved here.</a>
), encoding: "UTF-8")
end

puts "built #{out}: #{cards.size} changelog items on #{patches.size} patch pages, #{releases.size} release(s), #{civs.size} civs, "      "#{beliefs.sum { |_, l| l.size }} beliefs#{options[:preview] ? ' (preview)' : ''}"
