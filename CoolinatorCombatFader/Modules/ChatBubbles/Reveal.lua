local _, addon = ...

addon.ChatBubbles = addon.ChatBubbles or {}
local Reveal = {}
addon.ChatBubbles.Reveal = Reveal

function Reveal.SplitUtf8(text)
  local chars = {}
  if type(text) ~= "string" then return chars end
  for char in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    chars[#chars + 1] = char
  end
  return chars
end

function Reveal.GetCount(charCount, elapsed, cps, maxDuration)
  charCount = math.max(0, tonumber(charCount) or 0)
  if charCount == 0 then return 0 end
  local speed = math.max(1, tonumber(cps) or 22)
  local duration = math.min(charCount / speed, math.max(0.1, tonumber(maxDuration) or 2.2))
  if duration <= 0 then return charCount end
  local count = math.floor((math.max(0, tonumber(elapsed) or 0) / duration) * charCount)
  return math.max(1, math.min(charCount, count))
end

function Reveal.Start(state, message, now)
  state.message = message
  state.chars = Reveal.SplitUtf8(message)
  state.startedAt = tonumber(now) or 0
  state.complete = #state.chars <= 1
  return state
end

function Reveal.Reset(state)
  state.message = nil
  state.chars = nil
  state.startedAt = nil
  state.complete = false
end

function Reveal.GetText(state, now, cps, maxDuration)
  local chars = state.chars or {}
  local count = Reveal.GetCount(#chars, (tonumber(now) or 0) - (state.startedAt or 0), cps, maxDuration)
  if count >= #chars then state.complete = true end
  return table.concat(chars, "", 1, count), count
end
