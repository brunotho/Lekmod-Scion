# The topic patches (data/patches.txt): number, version, release state and the intro paragraph of each patch page.
module Patches
  Patch = Struct.new(:number, :version, :released, :planned, :title, :intro, keyword_init: true) do
    def released?
      !released.to_s.empty?
    end

    def file
      "patch-#{number}.html"
    end

    def label
      "Patch #{number}"
    end

    # "Released 2027-01-15", "Planned for 2027-02-12" or "Release date to be announced"
    def status
      return "Released #{released}" if released?
      planned.to_s.empty? ? "Release date to be announced" : "Planned for #{planned}"
    end
  end

  module_function

  def load(path)
    patches = []
    cur = nil
    File.read(path, encoding: "UTF-8").each_line do |line|
      line = line.rstrip
      next if line.start_with?("# ")
      if (m = /\A##\s+(\d+)\s*\z/.match(line))
        cur = Patch.new(number: m[1].to_i, intro: [])
        patches << cur
      elsif cur && (m = /\A(version|released|planned|title):\s*(.*)\z/.match(line))
        cur[m[1].to_sym] = m[2].strip
      elsif cur && !line.empty?
        cur.intro << line
      end
    end
    patches
  end

  # the page the site opens on: the newest released patch, else the first one
  def default(patches)
    patches.select(&:released?).max_by(&:number) || patches.min_by(&:number)
  end
end
