-- Blinded version for review (mask: true, or MS_MASKED=true): replace the Zenodo DOI of the
-- repository in the abstract (the Zenodo record names the author) with the anonymized copy
-- of the repository. The rest of the masking is done by apaquarto (`mask`,
-- `masked-citations`) and by `masked` in manuscript.qmd.

local anon = "https://anonymous.4open.science/r/Prequestions_EyeTracking-B118/"

local function is_masked(meta)
  if os.getenv("MS_MASKED") == "true" then return true end
  return meta.mask ~= nil and pandoc.utils.stringify(meta.mask) == "true"
end

local function swap(inlines)
  return pandoc.Inlines(inlines):walk({
    Str = function(s)
      if s.text:find("zenodo") then
        local trail = s.text:match("[.,;]$") or ""
        return pandoc.Str(anon .. trail)
      end
    end,
    Link = function(l)
      if l.target:find("zenodo") then return pandoc.Str(anon) end
    end,
  })
end

function Meta(meta)
  if not is_masked(meta) or meta.abstract == nil then return nil end
  local a = meta.abstract
  if pandoc.utils.type(a) == "Inlines" then
    meta.abstract = swap(a)
  elseif pandoc.utils.type(a) == "Blocks" then
    meta.abstract = pandoc.Blocks(a):walk({ Inlines = swap })
  end
  return meta
end
