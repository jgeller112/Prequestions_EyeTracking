-- Mark revised text in bold (PDF and Word)
--
-- In manuscript.qmd:
--   inline:     [revised text]{.rev}
--   paragraphs: ::: rev
--               revised paragraph(s)
--               :::
-- Set `show-revisions: false` in the YAML header to render the same text unmarked
-- (e.g., for the final accepted version); the markup can then stay in place.

local show = true

local function mark(inlines)
  return { pandoc.Strong(inlines) }
end

local function mark_blocks(blocks)
  return pandoc.Blocks(blocks):walk({
    Para = function(b) b.content = mark(b.content); return b end,
    Plain = function(b) b.content = mark(b.content); return b end,
    Header = function(b) b.content = mark(b.content); return b end,
  })
end

local function Span(el)
  if not el.classes:includes("rev") then return nil end
  if not show then return el.content end
  return mark(el.content)
end

local function Div(el)
  if not el.classes:includes("rev") then return nil end
  if not show then return el.content end
  return mark_blocks(el.content)
end

return {
  { Meta = function(meta)
      if meta["show-revisions"] == false then show = false end
    end },
  { Span = Span, Div = Div },
}
