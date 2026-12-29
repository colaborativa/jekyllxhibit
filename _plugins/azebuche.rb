# AZEBUCHE build helpers.
#
# 1. Before Jekyll reads the site, dither new or changed photos from
#    src/azebuche/raw into src/azebuche/dithered (tools/azebuche/dither.py).
# 2. Leave recordings marked `draft: true` out of the site.
# 3. Keep line breaks in lyrics: a new line in the text box is a new line
#    on the page (Markdown would otherwise join them).

require "open3"

module Azebuche
  RAW      = "src/azebuche/raw"
  DITHERED = "src/azebuche/dithered"
  SCRIPT   = "tools/azebuche/dither.py"

  def self.dither(site)
    raw = File.join(site.source, RAW)
    return unless Dir.exist?(raw)

    pythons = Gem.win_platform? ? %w(py python py python3) : %w(py python3 python)
    pythons.each do |py|
      begin
        out, status = Open3.capture2e(py, File.join(site.source, SCRIPT), raw, File.join(site.source, DITHERED))
      rescue SystemCallError
        next
      end
      out.each_line { |l| Jekyll.logger.info "Azebuche:", "dithered #{l.strip}" }
      return if status.success?
      raise "Azebuche: dither.py failed:\n#{out}"
    end
    raise "Azebuche: Python 3 with Pillow is needed to dither images (pip install Pillow)"
  end

  BLOCK = /\A\s*([#>|]|[-*+]\s|\d+[.)]\s)/

  def self.keep_line_breaks(text)
    lines = text.split("\n", -1)
    lines.each_with_index.map do |line, i|
      nxt = lines[i + 1]
      next line if nxt.nil? || line.strip.empty? || nxt.strip.empty?
      next line if line =~ BLOCK || nxt =~ BLOCK
      line.sub(/\\?\s*\z/, "  ")
    end.join("\n")
  end

end

Jekyll::Hooks.register :site, :after_reset do |site|
  Azebuche.dither(site)
end

Jekyll::Hooks.register :site, :post_read do |site|
  site.collections["azebuche"]&.docs&.reject! { |doc| doc.data["draft"] }
end

Jekyll::Hooks.register :azebuche, :pre_render do |doc|
  doc.content = Azebuche.keep_line_breaks(doc.content)
end

