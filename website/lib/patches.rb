# The topic patches (data/patches.txt): number, version, date and the intro paragraph of each patch page.
# One date per patch (user, 2026-11-30): before it the patch is "planned", from that day on (by the build date) "released".
require "date"

module Patches
  Patch = Struct.new(:number, :version, :previous, :date, :title, :intro, :today, keyword_init: true) do
    def released?
      d = parsed_date
      !d.nil? && d <= today
    end

    def parsed_date
      Date.iso8601(date.to_s) rescue nil
    end

    def file
      "patch-#{number}.html"
    end

    def label
      "Patch #{number}"
    end

    # "26 December 2026"
    def long_date
      d = parsed_date
      d && "#{d.day} #{d.strftime('%B %Y')}"
    end

    # released patches show no date (user, 2026-11-30); upcoming ones their planned date
    def status
      return "Released" if released?
      parsed_date ? "Planned for #{long_date}" : "Release date to be announced"
    end

    def art
      "assets/art/patch-#{number}.jpg"
    end
  end

  module_function

  def load(path, today: Date.today)
    patches = []
    cur = nil
    File.read(path, encoding: "UTF-8").each_line do |line|
      line = line.rstrip
      next if line.start_with?("# ")
      if (m = /\A##\s+(\d+)\s*\z/.match(line))
        cur = Patch.new(number: m[1].to_i, intro: [], today: today)
        patches << cur
      elsif cur && (m = /\A(version|previous|date|title):\s*(.*)\z/.match(line))
        cur[m[1].to_sym] = m[2].strip
      elsif cur && !line.empty?
        cur.intro << line
      end
    end
    # "{version}" in an intro = the patch's version line, so the text always names the current download
    patches.each { |p| p.intro = p.intro.map { |l| l.gsub("{version}", p.version.to_s) } }
    patches.each { |p| warn "data/patches.txt: patch #{p.number}: date #{p.date.inspect} is not YYYY-MM-DD" if !p.date.to_s.empty? && p.parsed_date.nil? }
    patches
  end

  # the page the site opens on: the newest released patch, else the first one
  def default(patches)
    patches.select(&:released?).max_by(&:number) || patches.min_by(&:number)
  end
end
