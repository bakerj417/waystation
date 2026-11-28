local _, ns = ...

---Builds the "new issue" link for /ws report. GitHub issue forms prefill a field from a query
---parameter named after the field's id (.github/ISSUE_TEMPLATE/bug.yml). Holds no player or realm
---names: only versions, health, professions and a map position.
---@class WSReportLink
local ReportLink = {}
ns.ReportLink = ReportLink

ReportLink.NEW_ISSUE = "https://github.com/bakerj417/waystation/issues/new"
ReportLink.TEMPLATE = "bug.yml"

---@class WSReportInfo
---@field version string addon version
---@field build string game version and build
---@field health string self-check summary
---@field professions string comma-separated profession names
---@field where string map ID and world position, or a note that none is available

---@param text string
---@return string
function ReportLink.encode(text)
  return (text:gsub("[^%w%-%._~]", function(char) return ("%%%02X"):format(char:byte()) end))
end

---@param info WSReportInfo
---@return string
function ReportLink.build(info)
  local fields = {
    { "template", ReportLink.TEMPLATE },
    { "addon-version", info.version },
    { "game-build", info.build },
    { "health", info.health },
    { "professions", info.professions },
    { "location", info.where },
  }
  local query = {}
  for i, field in ipairs(fields) do query[i] = field[1] .. "=" .. ReportLink.encode(field[2]) end
  return ReportLink.NEW_ISSUE .. "?" .. table.concat(query, "&")
end
