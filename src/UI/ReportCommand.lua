local _, ns = ...

---/ws report: shows a link to a new GitHub issue with the addon version, game build, health,
---professions and map position filled in. Nothing is sent anywhere; the player copies the link.
---@class WSReportCommand
local ReportCommand = {}
ns.UI.ReportCommand = ReportCommand

---@return WSReportInfo
function ReportCommand.info()
  local L, Api = ns.L, ns.Compat.Api
  local build = Api.getBuildInfo()
  local names = {}
  for _, profession in ipairs(ns.Finder.professions()) do names[#names + 1] = profession.name end
  local ctx = ns.Finder.context()
  local where = ctx and L.REPORT_WHERE:format(tostring(ctx.uiMapID), ctx.instanceId, ctx.wx, ctx.wy)
    or L.REPORT_NO_POSITION
  return {
    version = ns.version,
    build = build.version .. "." .. build.build,
    health = ns.UI.StatusLine.healthText(ns.db and ns.db.health),
    professions = #names > 0 and table.concat(names, ", ") or L.REPORT_NO_PROFESSIONS,
    where = where,
  }
end

function ReportCommand.show()
  local L = ns.L
  ns.UI.CopyDialog.show(L.REPORT_TITLE, L.REPORT_HINT, ns.ReportLink.build(ReportCommand.info()))
end

ns.UI.SlashCommands.register("report", ReportCommand.show)
