local _, addon = ...

local module = {
  id = "coolinator",
  requiredAddon = "Coolinator",
  title = "Coolinator",
  description = "Плавно настраивает прозрачность Coolinator по бою, наведению, цели и типу зоны.",
  optionsHeight = 320,
  defaults = {
    enabled = true,
    inCombatAlpha = 1,
    outOfCombatAlpha = 0,
    fadeDuration = 0.25,
    showOnHover = true,
    showOnEnemyTarget = true,
    enemyTargetAlpha = 0.75,
    keepVisibleInInstances = true,
    instanceAlpha = 0.75,
  },
  legacyKeys = {
    "enabled",
    "inCombatAlpha",
    "outOfCombatAlpha",
    "fadeDuration",
    "showOnHover",
    "showOnEnemyTarget",
    "enemyTargetAlpha",
    "keepVisibleInInstances",
    "instanceAlpha",
  },
}

local retryTicker
local currentRoot
local fadeElapsed = 0
local fadeStartAlpha = 1
local fadeTargetAlpha = 1
local lastDesiredAlpha
local lastStatusReason = ""

local function GetRoot()
  local anchor = _G.CoolinatorPrimaryGroupAnchor
  if not anchor or not anchor.GetNumPoints then
    return nil
  end

  for index = 1, anchor:GetNumPoints() do
    local _, relativeTo = anchor:GetPoint(index)
    if relativeTo then
      local parent = relativeTo:GetParent()
      if parent and parent ~= UIParent then
        return parent
      end

      return relativeTo
    end
  end

  return nil
end

local function IsProtectedInstance()
  local inInstance, instanceType = IsInInstance()
  if not inInstance then
    return false
  end

  return instanceType == "party"
    or instanceType == "raid"
    or instanceType == "scenario"
    or instanceType == "arena"
    or instanceType == "pvp"
end

local function IsMouseOverFrameTree(frame)
  if not frame then
    return false
  end

  if frame.IsMouseOver and frame:IsMouseOver() then
    return true
  end

  if type(frame.children) == "table" then
    for _, child in ipairs(frame.children) do
      if IsMouseOverFrameTree(child) then
        return true
      end
    end
  end

  return false
end

local function IsMouseOverCoolinator(root)
  return IsMouseOverFrameTree(root) or IsMouseOverFrameTree(_G.CoolinatorPrimaryGroupAnchor)
end

local function HasEnemyTarget()
  return UnitExists("target") and UnitCanAttack("player", "target")
end

local function DesiredAlpha(moduleDB, root)
  if not moduleDB.enabled then
    return 1, "управление выключено"
  end

  if moduleDB.keepVisibleInInstances and IsProtectedInstance() then
    return moduleDB.instanceAlpha, "инстанс"
  end

  if InCombatLockdown() then
    return moduleDB.inCombatAlpha, "бой"
  end

  if moduleDB.showOnHover and IsMouseOverCoolinator(root) then
    return moduleDB.inCombatAlpha, "наведение"
  end

  if moduleDB.showOnEnemyTarget and HasEnemyTarget() then
    return moduleDB.enemyTargetAlpha, "вражеская цель"
  end

  return moduleDB.outOfCombatAlpha, "вне боя"
end

local function SetFadeTarget(root, alpha, reason)
  if root ~= currentRoot then
    currentRoot = root
    lastDesiredAlpha = nil
  end

  if lastDesiredAlpha == alpha and lastStatusReason == reason then
    return
  end

  lastDesiredAlpha = alpha
  lastStatusReason = reason
  fadeElapsed = 0
  fadeStartAlpha = root:GetAlpha()
  fadeTargetAlpha = alpha
end

function module:Apply(moduleDB, immediate)
  local root = GetRoot()
  if not root then
    currentRoot = nil
    return false, "Статус: ожидаю фрейм Coolinator"
  end

  local alpha, reason = DesiredAlpha(moduleDB, root)
  SetFadeTarget(root, alpha, reason)

  if immediate and (moduleDB.fadeDuration or 0) <= 0 then
    root:SetAlpha(fadeTargetAlpha)
  end

  return true, "Статус: " .. reason .. ", alpha " .. addon.Percent(root:GetAlpha())
end

function module:Update(moduleDB, elapsed)
  local root = GetRoot()
  if not root then
    currentRoot = nil
    return nil
  end

  local alpha, reason = DesiredAlpha(moduleDB, root)
  SetFadeTarget(root, alpha, reason)

  local duration = math.max(0, moduleDB.fadeDuration or 0)
  if duration <= 0 then
    root:SetAlpha(fadeTargetAlpha)
  elseif root:GetAlpha() ~= fadeTargetAlpha then
    fadeElapsed = math.min(duration, fadeElapsed + elapsed)
    local progress = fadeElapsed / duration
    local nextAlpha = fadeStartAlpha + (fadeTargetAlpha - fadeStartAlpha) * progress
    root:SetAlpha(nextAlpha)
  end

  return "Статус: " .. lastStatusReason .. ", alpha " .. addon.Percent(root:GetAlpha())
end

function module:ResetState()
  currentRoot = nil
  fadeElapsed = 0
  fadeStartAlpha = 1
  fadeTargetAlpha = 1
  lastDesiredAlpha = nil
  lastStatusReason = ""
end

function module:Initialize()
  self:ResetState()
end

function module:OnEvent(_, event)
  if event ~= "PLAYER_LOGIN" then
    return
  end

  if _G.CoolinatorPrimaryGroupAnchor then
    pcall(hooksecurefunc, _G.CoolinatorPrimaryGroupAnchor, "SetAllPoints", function()
      addon.ApplyModules(true)
    end)
  end

  if retryTicker then
    return
  end

  retryTicker = C_Timer.NewTicker(1, function(ticker)
    if self:Apply(addon.GetModuleDB(self), true) then
      ticker:Cancel()
      retryTicker = nil
    end
  end, 20)
end

function module:BuildOptions(parent, moduleDB, ui)
  ui.CreateCheckbox(parent, "Включить управление Coolinator", 0, function()
    return moduleDB.enabled
  end, function(value)
    moduleDB.enabled = value and true or false
  end)

  ui.CreateStepper(parent, "Alpha в бою", -40, ui.Percent, 0.1, 0, 1, function()
    return moduleDB.inCombatAlpha
  end, function(value)
    moduleDB.inCombatAlpha = value
  end)

  ui.CreateStepper(parent, "Alpha вне боя", -74, ui.Percent, 0.1, 0, 1, function()
    return moduleDB.outOfCombatAlpha
  end, function(value)
    moduleDB.outOfCombatAlpha = value
  end)

  ui.CreateStepper(parent, "Плавность", -108, ui.Seconds, 0.05, 0, 2, function()
    return moduleDB.fadeDuration
  end, function(value)
    moduleDB.fadeDuration = value
  end)

  ui.CreateCheckbox(parent, "Показывать по наведению", -144, function()
    return moduleDB.showOnHover
  end, function(value)
    moduleDB.showOnHover = value and true or false
  end)

  ui.CreateCheckbox(parent, "Показывать при вражеской цели", -176, function()
    return moduleDB.showOnEnemyTarget
  end, function(value)
    moduleDB.showOnEnemyTarget = value and true or false
  end)

  ui.CreateStepper(parent, "Alpha цели-врага", -210, ui.Percent, 0.1, 0, 1, function()
    return moduleDB.enemyTargetAlpha
  end, function(value)
    moduleDB.enemyTargetAlpha = value
  end)

  ui.CreateCheckbox(parent, "Не скрывать в подземельях, рейдах и PvP", -246, function()
    return moduleDB.keepVisibleInInstances
  end, function(value)
    moduleDB.keepVisibleInInstances = value and true or false
  end)

  ui.CreateStepper(parent, "Alpha инстанса", -280, ui.Percent, 0.1, 0, 1, function()
    return moduleDB.instanceAlpha
  end, function(value)
    moduleDB.instanceAlpha = value
  end)
end

addon.RegisterModule(module)
