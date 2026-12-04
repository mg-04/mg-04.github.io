# Local builds only. GitHub Pages does not load the Gemfile, so this never runs there.
# With a yolov8-project checkout beside this repo, /projects/radhard-cnn/ shows its
# hw/blocks.toml; without one this does nothing and the page reads GitHub.
require "fileutils"
require "pathname"

module TrackerLocal
  DEFAULT = "../yolov8-project/hw/blocks.toml" # relative to the site; TRACKER_TOML overrides

  def self.toml(site)
    path = File.expand_path(ENV["TRACKER_TOML"] || DEFAULT, site.source)
    File.file?(path) ? path : nil
  end

  # jekyll watches only the site, so touch a watched file when the checkout's copy changes
  def self.watch(site, path)
    return if @watching || !site.config["watch"]

    @watching = true
    nudge = File.join(site.source, "_data", "radhard_cnn", "tasks.json")
    Thread.new do
      seen = File.mtime(path)
      loop do
        sleep 1
        now = File.mtime(path) rescue next
        next if now == seen

        seen = now
        FileUtils.touch(nudge) if File.file?(nudge)
      end
    end
  end
end

Jekyll::Hooks.register :site, :post_read do |site|
  path = TrackerLocal.toml(site) or next
  shown = Pathname.new(path).relative_path_from(Pathname.new(site.source)).to_s
  (site.data["radhard_cnn"] ||= {})["local"] = { "path" => shown, "toml" => File.read(path, encoding: "utf-8") }
  # an incremental build (-I) would otherwise skip a page whose own source did not change
  site.documents.each { |d| site.regenerator.force(d.path) if d.data["cards"] }
  TrackerLocal.watch(site, path)
end
