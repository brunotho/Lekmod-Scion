# Snapshots of the Civilopedia page (policies, civilizations, beliefs) for the topic patches 1-3.
# Patch 4 is the full game and read live from LEKMOD/Override; patches 1-3 need their own Override files, which
# tools/dev/patch_layers.py builds from the layers in patches/ (it needs the base game files, so it only runs on
# the PC with the game, not on GitHub). This script builds them and saves what the page shows into
# website/data/civilopedia/patch-<N>.bin. Rerun it after data changes; website/build.rb warns when a snapshot is
# older than the files it was made from.
#
#   ruby website/gen_civilopedia.rb           build the snapshots
#   ruby website/gen_civilopedia.rb --check   only report stale snapshots (exit 1 if any)
require "digest"
require "tmpdir"
require_relative "lib/civs"
require_relative "lib/policy_trees"
require_relative "lib/beliefs"

module CivilopediaSnapshots
  ROOT = File.expand_path("..", __dir__)
  DIR = File.join(ROOT, "website", "data", "civilopedia")
  PATCHES = [1, 2, 3].freeze

  module_function

  def file(patch)
    File.join(DIR, "patch-#{patch}.bin")
  end

  # the inputs of a snapshot: the Override files, the layers, the build tool
  def input_hash
    files = [File.join(ROOT, "LEKMOD", "Override", "CIV5Units.xml"), File.join(ROOT, "LEKMOD", "Override", "CIV5Units_Mongol.xml")] +
            Dir[File.join(ROOT, "patches", "*")].sort.reject { |f| f.end_with?(".dds") } +   # menu pictures don't matter
            [File.join(ROOT, "tools", "dev", "patch_layers.py")]
    d = Digest::SHA256.new
    files.each { |f| d << File.basename(f) << File.binread(f).gsub("\r\n", "\n") }
    d.hexdigest
  end

  # { hash:, trees:, civs:, beliefs: } or nil
  def load(patch)
    return nil unless File.exist?(file(patch))
    Marshal.load(File.binread(file(patch)))
  end

  def stale?(snap, hash = input_hash)
    snap.nil? || snap[:hash] != hash
  end

  def build
    Dir.mkdir(DIR) unless Dir.exist?(DIR)
    hash = input_hash
    PATCHES.each do |p|
      Dir.mktmpdir("lekpedia") do |tmp|
        ok = system("python", File.join(ROOT, "tools", "dev", "patch_layers.py"), "build", p.to_s, tmp, out: File::NULL)
        abort "patch_layers.py build #{p} failed" unless ok
        trees = PolicyTrees.load(tmp)
        snap = { hash: hash, trees: trees.values.reject { |t| t.nodes.empty? }, civs: Civs.load(tmp), beliefs: Beliefs.load(tmp) }
        File.binwrite(file(p), Marshal.dump(snap))
        puts "patch #{p}: #{snap[:civs].size} civs, #{snap[:trees].size} policy trees, #{snap[:beliefs].sum { |_, l| l.size }} beliefs"
      end
    end
  end
end

if $PROGRAM_NAME == __FILE__
  if ARGV.include?("--check")
    hash = CivilopediaSnapshots.input_hash
    stale = CivilopediaSnapshots::PATCHES.select { |p| CivilopediaSnapshots.stale?(CivilopediaSnapshots.load(p), hash) }
    puts stale.empty? ? "Civilopedia snapshots are current" : "stale Civilopedia snapshots: patch #{stale.join(', ')} (run ruby website/gen_civilopedia.rb)"
    exit(stale.empty? ? 0 : 1)
  end
  CivilopediaSnapshots.build
end
