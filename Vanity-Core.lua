-- =========================================================================
-- VANITY: Modular Character Description Manager
-- A central script interface for Mudlet, allowing you to easily swap and
-- build character descriptions in Achaea without relying on XML packages.
-- Author: Solina (https://github.com/solina-the-hawk/vanity/)
-- Version: 1.2.5
-- =========================================================================
Vanity = Vanity or {}

-- =========================================================================
-- Configuration & State Variables
-- =========================================================================
Vanity.config = {
    colors = {
        border    = "<medium_orchid>",
        prefix    = "<orchid>",
        text      = "<white>",
        highlight = "<gold>",
        error     = "<red>",
        warning   = "<orange>"
    },
    limits = {
        main = 2034,
        element = 75,
        pose = 60
    },
    mode = Vanity.config and Vanity.config.mode or "standard",
    gagGameEcho = true,
    debug = false
}

Vanity.currentDescription = Vanity.currentDescription or nil
Vanity.descriptions = Vanity.descriptions or {}
Vanity.elements = Vanity.elements or {}
Vanity.addon = Vanity.addon or { text = "", enabled = false }
Vanity.poses = Vanity.poses or {}
Vanity.currentPose = Vanity.currentPose or { type = "None", text = "Not set" }
Vanity.voices = Vanity.voices or {}
Vanity.accents = Vanity.accents or {}
Vanity.currentVoice = Vanity.currentVoice or "None"
Vanity.currentAccent = Vanity.currentAccent or "None"
Vanity.lastRoom = Vanity.lastRoom or 0
Vanity.level = Vanity.level or 0
Vanity.hasPoses = Vanity.hasPoses or false
Vanity.disablePoses = Vanity.disablePoses or false
Vanity.naturalDescription = Vanity.naturalDescription or nil
Vanity.hasMetamorphosis = Vanity.hasMetamorphosis or false
Vanity.currentForm = Vanity.currentForm or "None"
Vanity.morphs = Vanity.morphs or {}
Vanity.preMorphDescription = Vanity.preMorphDescription or nil
Vanity.preMorphMode = Vanity.preMorphMode or nil
Vanity.preMorphPose = Vanity.preMorphPose or nil
Vanity.preMorphVoice = Vanity.preMorphVoice or nil
Vanity.preMorphAccent = Vanity.preMorphAccent or nil
Vanity.pendingMorph = Vanity.pendingMorph or nil
Vanity.knownForms = {
    "squirrel", "wildcat", "wolf", "turtle", "jackdaw",
    "cheetah", "owl", "hyena", "condor", "gopher",
    "sloth", "bear", "nightingale", "elephant", "wolverine",
    "icewyrm", "eagle", "gorilla", "jaguar", "basilisk"
}

-- Complex Mode Variables
Vanity.phrases = Vanity.phrases or {}
Vanity.activeSlots = Vanity.activeSlots or {}
Vanity.slotBindings = Vanity.slotBindings or {}

-- =========================================================================
-- Standardized Output & Utilities
-- =========================================================================
function Vanity.echo(msg)
    local c = Vanity.config.colors
    cecho(string.format("\n%s[Vanity]:<reset> %s\n", c.prefix, msg))
end

function Vanity.checkStyle(text)
    local t = text:lower()
    local warnings = {}
    
    if t:match("wearing") or t:match("dressed in") or t:match("clothes") or t:match("cloak") or t:match("wielding") or t:match("holding") then
        table.insert(warnings, "Clothing/Items: The game automatically shows your inventory and worn items. Adding clothes here may contradict your actual gear.")
    end
    
    if t:match(" is a human") or t:match(" is a dwarf") or t:match(" male ") or t:match(" female ") then
        table.insert(warnings, "Race/Gender: Achaea automatically prepends your race and gender. You don't need to repeat it.")
    end
    
    if t:match("makes you feel") or t:match("you can't help but") or t:match("intimidating you") then
        table.insert(warnings, "Godmoding: Remember to describe only what people *see*, rather than telling them how to feel or react.")
    end
    
    if #warnings > 0 then
        local c = Vanity.config.colors
        Vanity.echo(string.format("%sStyle Guidance Hints:<reset>", c.warning))
        for _, w in ipairs(warnings) do
            cecho(string.format("  %s*%s %s%s<reset>\n", c.highlight, c.text, c.text, w))
        end
    end
end

function Vanity.gagEcho()
    if not Vanity.config.gagGameEcho then return end
    
    if Vanity.gagStartTrig then killTrigger(Vanity.gagStartTrig) end
    
    Vanity.gagBuffer = {}
    
    Vanity.gagStartTrig = tempRegexTrigger("^(Your previous description was:|This is now how you appear:)", function()
        deleteLine()
        
        if Vanity.config.debug then Vanity.echo("GAG START triggered by: " .. line) end
        if Vanity.gagEaterTrig then killTrigger(Vanity.gagEaterTrig) end
        
        Vanity.gagEaterTrig = tempRegexTrigger("^.*$", function()
            if Vanity.config.debug then
                cecho("<red>[EATING]:<reset> " .. line .. "\n")
            end
            
            if string.find(line, "try LOOK ME.", 1, true) then
                deleteLine()
                killTrigger(Vanity.gagEaterTrig)
                Vanity.gagEaterTrig = nil
                Vanity.gagBuffer = {} 
                if Vanity.config.debug then Vanity.echo("GAG STOPPED safely at LOOK ME anchor.") end
            else
                table.insert(Vanity.gagBuffer, line)
                deleteLine()
            end
        end)
        
        tempTimer(0.4, function() 
            if Vanity.gagEaterTrig then 
                killTrigger(Vanity.gagEaterTrig) 
                Vanity.gagEaterTrig = nil
                
                if #Vanity.gagBuffer > 0 then
                    if Vanity.config.debug then Vanity.echo("GAG FAILSAFE: Restoring " .. #Vanity.gagBuffer .. " eaten lines.") end
                    for _, bufferedLine in ipairs(Vanity.gagBuffer) do
                        echo(bufferedLine .. "\n")
                    end
                end
                Vanity.gagBuffer = {}
            end 
        end)
    end)
    
    tempTimer(2, function() 
        if Vanity.gagStartTrig then 
            killTrigger(Vanity.gagStartTrig)
            Vanity.gagStartTrig = nil 
            if Vanity.config.debug then Vanity.echo("Gag Start Trigger expired waiting for Achaea.") end
        end 
    end)
end

function Vanity.smartConcat(parts)
    local processed = {}
    
    for _, part in ipairs(parts) do
        local text = part:gsub("%s+$", "")
        
        if text ~= "" then
            if not text:match("[%.%?!]$") then
                text = text .. "."
            end
            table.insert(processed, text)
        end
    end
    
    return table.concat(processed, " ")
end

function Vanity.onRoomMove()
    if not gmcp or not gmcp.Room or not gmcp.Room.Info then return end
    
    local currentRoom = gmcp.Room.Info.num
    
    if Vanity.lastRoom ~= 0 and Vanity.lastRoom ~= currentRoom then
        if Vanity.currentPose.type == "TPOSE" then
            Vanity.currentPose = { type = "None", text = "Not set" }
            Vanity.save()
            if Vanity.config.debug then Vanity.echo("TPOSE silently cleared due to room movement.") end
        end
    end
    
    Vanity.lastRoom = currentRoom
end

-- =========================================================================
-- Data Management & Migration
-- =========================================================================
function Vanity.save()
    local baseDir = getMudletHomeDir() .. "/Vanity"
    if not lfs.attributes(baseDir) then 
        lfs.mkdir(baseDir) 
    end
    
    local data = {
        config_mode = Vanity.config.mode,
        descriptions = Vanity.descriptions,
        currentDescription = Vanity.currentDescription,
        elements = Vanity.elements,
        addon = Vanity.addon,
        poses = Vanity.poses,
        currentPose = Vanity.currentPose,
        voices = Vanity.voices,
        accents = Vanity.accents,
        currentVoice = Vanity.currentVoice,
        currentAccent = Vanity.currentAccent,
        level = Vanity.level,
        hasPoses = Vanity.hasPoses,
        disablePoses = Vanity.disablePoses,
        naturalDescription = Vanity.naturalDescription,
        hasMetamorphosis = Vanity.hasMetamorphosis,
        currentForm = Vanity.currentForm,
        morphs = Vanity.morphs,
        preMorphDescription = Vanity.preMorphDescription,
        preMorphMode = Vanity.preMorphMode,
        preMorphPose = Vanity.preMorphPose,
        preMorphVoice = Vanity.preMorphVoice,
        preMorphAccent = Vanity.preMorphAccent,
        phrases = Vanity.phrases,
        activeSlots = Vanity.activeSlots,
        slotBindings = Vanity.slotBindings
    }
    
    local mainFile = baseDir .. "/Vanity_Data.lua"
    local tempFile = baseDir .. "/Vanity_Data.tmp"
    local backupFile = baseDir .. "/Vanity_Data.bak"
    
    table.save(tempFile, data)
    
    if io.exists(tempFile) then
        if io.exists(mainFile) then
            if io.exists(backupFile) then
                os.remove(backupFile)
            end
            os.rename(mainFile, backupFile)
        end
        os.rename(tempFile, mainFile)
    else
        Vanity.echo(string.format("%sERROR: Failed to save Vanity data to temporary file. Your data may not be saved!<reset>", Vanity.config.colors.error))
    end
end

function Vanity.load()
    local baseDir = getMudletHomeDir() .. "/Vanity"
    local newFile = baseDir .. "/Vanity_Data.lua"
    
    if io.exists(newFile) then
        local data = {}
        table.load(newFile, data)
        
        Vanity.config.mode = data.config_mode or "standard"
        Vanity.activeSlots = data.activeSlots or {}
        Vanity.slotBindings = data.slotBindings or {}
        Vanity.descriptions = data.descriptions or {}
        Vanity.currentDescription = data.currentDescription or nil
        Vanity.elements = data.elements or data.components or {} 
        Vanity.addon = data.addon or { text = "", enabled = false }
        Vanity.poses = data.poses or {}
        Vanity.currentPose = data.currentPose or { type = "None", text = "Not set" }
        Vanity.voices = data.voices or {}
        Vanity.accents = data.accents or {}
        Vanity.currentVoice = data.currentVoice or "None"
        Vanity.currentAccent = data.currentAccent or "None"
        Vanity.level = data.level or Vanity.level or 0
        if data.hasPoses ~= nil then
            Vanity.hasPoses = data.hasPoses
        elseif Vanity.level and Vanity.level > 0 then
            Vanity.hasPoses = (Vanity.level >= 50)
        else
            Vanity.hasPoses = false
        end
        if data.disablePoses ~= nil then
            Vanity.disablePoses = data.disablePoses
        end
        Vanity.naturalDescription = data.naturalDescription or nil
        Vanity.hasMetamorphosis = data.hasMetamorphosis or false
        Vanity.currentForm = data.currentForm or "None"
        Vanity.morphs = data.morphs or {}
        
        -- Purge any accidental natural mappings from morphs and assign to naturalDescription
        for _, reserved in ipairs({"natural", "normal", "default", "mortal"}) do
            if Vanity.morphs[reserved] then
                if not Vanity.naturalDescription and Vanity.descriptions[reserved] then
                    Vanity.naturalDescription = reserved
                end
                Vanity.morphs[reserved] = nil
            end
        end
        
        Vanity.preMorphDescription = data.preMorphDescription or nil
        Vanity.preMorphMode = data.preMorphMode or nil
        Vanity.preMorphPose = data.preMorphPose or nil
        Vanity.preMorphVoice = data.preMorphVoice or nil
        Vanity.preMorphAccent = data.preMorphAccent or nil
        
        for form, val in pairs(Vanity.morphs) do
            if type(val) == "string" then
                Vanity.morphs[form] = { desc = val }
            end
        end
        
        local oldPhrases = data.phrases or {}
        Vanity.phrases = {}
        local phrasesMigrated = false
        
        for oldKey, v in pairs(oldPhrases) do
            if type(v) == "string" then
                Vanity.phrases["general:" .. oldKey] = { subject = "general", variant = oldKey, text = v }
                phrasesMigrated = true
            elseif v.category and not v.subject then
                local subj = v.category
                local var = oldKey
                if string.find(oldKey, "%-") then
                    subj = string.match(oldKey, "^([%w]+)%-") or subj
                    var = string.match(oldKey, "%-([%w]+)$") or var
                end
                local compKey = string.format("%s:%s", subj, var)
                Vanity.phrases[compKey] = { subject = subj, variant = var, text = v.text }
                phrasesMigrated = true
            else
                Vanity.phrases[oldKey] = v
            end
        end
        
        for slotNum, slotKey in pairs(Vanity.activeSlots) do
            if not string.find(slotKey, ":") then
                for compKey, pData in pairs(Vanity.phrases) do
                    if pData.variant == slotKey or (pData.subject .. "-" .. pData.variant) == slotKey then
                        Vanity.activeSlots[slotNum] = compKey
                        phrasesMigrated = true
                        break
                    end
                end
            end
        end

        if phrasesMigrated then 
            Vanity.save() 
            Vanity.echo("Migrated older phrases to the new Subject:Variant format.")
        end

        local descMigrated = false
        for k, v in pairs(Vanity.descriptions) do
            if type(v) == "string" then
                Vanity.descriptions[k] = {
                    name = k:gsub("^%l", string.upper), 
                    content = v
                }
                descMigrated = true
            end
        end
        if descMigrated then 
            Vanity.save() 
            Vanity.echo("Migrated older descriptions to the new Keyword/Name format.")
        end
    end
end

-- =========================================================================
-- Standard Mode: Main Descriptions
-- =========================================================================
function Vanity.addDescription(keyword, name, content)
    keyword = keyword:lower()
    local c = Vanity.config.colors
    
    if Vanity.descriptions[keyword] then
        Vanity.echo(string.format("%sKeyword '%s' already exists! Use %svanity update%s instead.<reset>", c.error, keyword, c.highlight, c.error))
        return
    end
    Vanity.performSaveLogic(keyword, name, content, "added")
end

function Vanity.updateDescription(keyword, name, content)
    keyword = keyword:lower()
    local c = Vanity.config.colors
    
    if not Vanity.descriptions[keyword] then
        Vanity.echo(string.format("%sKeyword '%s' not found! Use %svanity add%s to create a new one.<reset>", c.error, keyword, c.highlight, c.error))
        return
    end
    
    name = name or Vanity.descriptions[keyword].name
    Vanity.performSaveLogic(keyword, name, content, "updated")
end

function Vanity.performSaveLogic(keyword, name, content, actionWord)
    local c = Vanity.config.colors
    local length = content:len()
    local max = Vanity.config.limits.main
    
    if length > max then
        Vanity.echo(string.format("%sERROR: Description is %d characters. The Achaea limit is %d!<reset>", c.error, length, max))
        return
    elseif length > (max - 100) then
        Vanity.echo(string.format("%sWARNING: Description is %d characters. You are very close to the %d limit!<reset>", c.warning, length, max))
    end
    
    Vanity.checkStyle(content)
    Vanity.descriptions[keyword] = { name = name, content = content }
    Vanity.save()
    Vanity.echo(string.format("%sDescription [%s%s%s] '%s%s%s' has been %s.<reset>", c.text, c.highlight, keyword, c.text, c.highlight, name, c.text, actionWord))
end

function Vanity.copyDescription(oldKey, newKey, newName)
    oldKey = oldKey:lower()
    newKey = newKey:lower()
    local c = Vanity.config.colors
    
    if not Vanity.descriptions[oldKey] then
        Vanity.echo(string.format("%sSource keyword '%s' not found.<reset>", c.error, oldKey))
        return
    end
    if Vanity.descriptions[newKey] then
        Vanity.echo(string.format("%sDestination keyword '%s' already exists! Pick a new keyword.<reset>", c.error, newKey))
        return
    end
    
    local content = Vanity.descriptions[oldKey].content
    Vanity.descriptions[newKey] = { name = newName, content = content }
    Vanity.save()
    Vanity.echo(string.format("%sCopied [%s] to new description [%s%s%s] '%s%s%s'.<reset>", c.text, oldKey, c.highlight, newKey, c.text, c.highlight, newName, c.text))
end

function Vanity.deleteDescription(keyword, confirmText)
    keyword = keyword:lower()
    local c = Vanity.config.colors
    
    if not Vanity.descriptions[keyword] then
        Vanity.echo(string.format("%sKeyword '%s' not found.<reset>", c.error, keyword))
        return
    end
    
    local confirm = confirmText and confirmText:match("^%s*(.-)%s*$"):upper() or ""
    if confirm ~= "CONFIRM" then
        Vanity.echo(string.format("%sTo delete this description, you must type: %svanity delete %s CONFIRM<reset>", c.warning, c.highlight, keyword))
        return
    end
    
    local name = Vanity.descriptions[keyword].name
    Vanity.descriptions[keyword] = nil
    if Vanity.currentDescription == keyword then
        Vanity.currentDescription = nil
    end
    if Vanity.preMorphDescription == keyword then
        Vanity.preMorphDescription = nil
    end
    Vanity.save()
    Vanity.echo(string.format("%sDescription [%s%s%s] '%s%s%s' deleted.<reset>", c.text, c.highlight, keyword, c.text, c.highlight, name, c.text))
end

function Vanity.useDescription(keyword)
    keyword = keyword:lower()
    local c = Vanity.config.colors
    
    if Vanity.descriptions[keyword] then
        local finalContent = Vanity.descriptions[keyword].content
        
        if Vanity.addon.enabled and Vanity.addon.text ~= "" then
            finalContent = finalContent .. " " .. Vanity.addon.text
        end
        
        local length = finalContent:len()
        local max = Vanity.config.limits.main
        
        if length > max then
            Vanity.echo(string.format("%sERROR: With your add-on, the description is %d characters. The Achaea limit is %d! Try disabling the add-on or shortening the description.<reset>", c.error, length, max))
            return
        elseif length > (max - 100) then
            Vanity.echo(string.format("%sWARNING: With your add-on, the description is %d characters. You are very close to the %d limit!<reset>", c.warning, length, max))
        end
        
        Vanity.currentDescription = keyword
        
        Vanity.gagEcho()
        if not Vanity.naturalDescription and not Vanity.isMorphKeyword(keyword) and Vanity.currentForm == "None" then
            Vanity.naturalDescription = keyword
            Vanity.save()
        end

        send("DESCRIBE SELF " .. finalContent)
        
        local addonMsg = (Vanity.addon.enabled and Vanity.addon.text ~= "") and " (with add-on)" or ""
        Vanity.echo(string.format("%sApplied description '%s%s%s'%s.<reset>", c.text, c.highlight, Vanity.descriptions[keyword].name, c.text, addonMsg))
    else
        Vanity.echo(string.format("%sKeyword '%s' not found.<reset>", c.error, keyword))
    end
end

function Vanity.showDescription(keyword)
    keyword = keyword:lower()
    local c = Vanity.config.colors
    
    if Vanity.descriptions[keyword] then
        local data = Vanity.descriptions[keyword]
        cecho(string.format("\n%s=======================================================================<reset>", c.border))
        cecho(string.format("\n%s                 V A N I T Y : %s%s %s(%s)<reset>", c.border, c.highlight, data.name:upper(), c.prefix, keyword))
        cecho(string.format("\n%s=======================================================================<reset>\n", c.border))
        cecho(string.format("%s%s<reset>\n", c.text, data.content))
        
        if Vanity.addon.enabled and Vanity.addon.text ~= "" then
            cecho(string.format("\n%s(Add-on Active): %s%s<reset>\n", c.highlight, c.text, Vanity.addon.text))
        end
        
        cecho(string.format("%s=======================================================================<reset>\n", c.border))
    else
        Vanity.echo(string.format("%sKeyword '%s' not found.<reset>", c.error, keyword))
    end
end

function Vanity.editDescription(keyword)
    keyword = keyword:lower()
    local c = Vanity.config.colors
    
    if Vanity.descriptions[keyword] then
        local data = Vanity.descriptions[keyword]
        clearCmdLine()
        appendCmdLine(string.format("vanity update %s \"%s\" %s", keyword, data.name, data.content))
        Vanity.echo(string.format("%sDescription [%s%s%s] loaded into your command line. Edit it and press Enter to save!<reset>", c.text, c.highlight, keyword, c.text))
    else
        Vanity.echo(string.format("%sKeyword '%s' not found.<reset>", c.error, keyword))
    end
end

function Vanity.listDescriptions()
    local c = Vanity.config.colors
    cecho(string.format("\n%s=======================================================================<reset>", c.border))
    cecho(string.format("\n%s                        V A N I T Y   L I S T                          <reset>", c.border))
    cecho(string.format("\n%s=======================================================================<reset>\n", c.border))
    
    local maxKeyLen = 10
    local maxNameLen = 20
    for k, d in pairs(Vanity.descriptions) do
        if #k > maxKeyLen then maxKeyLen = #k end
        if #d.name > maxNameLen then maxNameLen = #d.name end
    end
    
    local count = 0
    for keyword, data in pairs(Vanity.descriptions) do
        local preview = string.sub(data.content, 1, 35)
        if string.len(data.content) > 35 then preview = preview .. "..." end
        
        local keyPad = keyword .. string.rep(" ", maxKeyLen - #keyword)
        local namePad = data.name .. string.rep(" ", maxNameLen - #data.name)
        
        cecho("  ")
        cechoLink(string.format("%s[%s]<reset>", c.highlight, keyPad), [[Vanity.useDescription("]]..keyword..[[")]], "Click to activate " .. data.name, true)
        cecho(string.format(" %s%s<reset> : %s%s<reset>\n", c.prefix, namePad, c.text, preview))
        count = count + 1
    end
    
    if count == 0 then
        cecho(string.format("\n%sNo descriptions saved yet. Use %svanity add <keyword> \"<Name>\" <desc>%s to create one.<reset>\n", c.text, c.highlight, c.text))
    end
    
    Vanity.listPhrases()
end

-- =========================================================================
-- Complex Mode: Phrases & Slots
-- =========================================================================
function Vanity.setMode(mode)
    local c = Vanity.config.colors
    mode = mode:lower()
    if mode == "standard" or mode == "complex" then
        Vanity.config.mode = mode
        Vanity.save()
        Vanity.echo(string.format("%sVanity is now operating in %s%s%s mode.<reset>", c.text, c.highlight, mode:upper(), c.text))
    else
        Vanity.echo(string.format("%sInvalid mode. Please use 'standard' or 'complex'.<reset>", c.error))
    end
end

function Vanity.addPhrase(subject, variant, text)
    subject = subject:lower():trim()
    variant = variant:lower():trim()
    local c = Vanity.config.colors
    
    local compositeKey = string.format("%s:%s", subject, variant)
    
    Vanity.phrases[compositeKey] = { 
        subject = subject, 
        variant = variant, 
        text = text 
    }
    
    Vanity.save()
    Vanity.echo(string.format("%sPhrase registered as %s%s:%s%s.<reset>", c.text, c.highlight, subject, variant, c.text))
end

function Vanity.setSlot(slotNum, inputKey)
    slotNum = tonumber(slotNum)
    inputKey = inputKey:lower():trim()
    local c = Vanity.config.colors
    local targetKey = inputKey

    if not string.find(inputKey, ":") then
        local boundSubject = Vanity.slotBindings[slotNum]
        if boundSubject and Vanity.phrases[string.format("%s:%s", boundSubject, inputKey)] then
            targetKey = string.format("%s:%s", boundSubject, inputKey)
        end
    end

    if not Vanity.phrases[targetKey] then
        Vanity.echo(string.format("%sPhrase '%s' not found! Check your spelling or phrase list.<reset>", c.error, inputKey))
        return
    end

    local phraseData = Vanity.phrases[targetKey]
    local requiredSubject = Vanity.slotBindings[slotNum]
    
    if requiredSubject and requiredSubject ~= phraseData.subject then
        Vanity.echo(string.format("%sCannot assign! Slot %s%d%s is bound to subject '%s', but this phrase belongs to '%s'.<reset>", 
            c.error, c.highlight, slotNum, c.error, requiredSubject, phraseData.subject))
        return
    end
    
    Vanity.activeSlots[slotNum] = targetKey
    Vanity.save()
    Vanity.echo(string.format("%sSlot %s%d%s set to phrase [%s%s%s].<reset>", c.text, c.highlight, slotNum, c.text, c.highlight, targetKey, c.text))
    
    if Vanity.config.mode == "complex" then
        Vanity.previewComplexDescription()
    end
end

function Vanity.bindSlot(slotNum, category)
    slotNum = tonumber(slotNum)
    category = category:lower()
    local c = Vanity.config.colors

    Vanity.slotBindings[slotNum] = category
    Vanity.save()
    Vanity.echo(string.format("%sSlot %s%d%s is now strictly bound to the '%s%s%s' category.<reset>", c.text, c.highlight, slotNum, c.text, c.highlight, category, c.text))
end

function Vanity.unbindSlot(slotNum)
    slotNum = tonumber(slotNum)
    local c = Vanity.config.colors

    if Vanity.slotBindings[slotNum] then
        Vanity.slotBindings[slotNum] = nil
        Vanity.save()
        Vanity.echo(string.format("%sSlot %s%d%s is no longer bound to a specific category.<reset>", c.text, c.highlight, slotNum, c.text))
    else
        Vanity.echo(string.format("%sSlot %d is not currently bound to any category.<reset>", c.error, slotNum))
    end
end

function Vanity.swapSlots(slotA, slotB)
    slotA = tonumber(slotA)
    slotB = tonumber(slotB)
    local c = Vanity.config.colors

    if slotA == slotB then
        Vanity.echo(string.format("%sYou cannot move a slot to itself.<reset>", c.error))
        return
    end

    local keyA = Vanity.activeSlots[slotA]
    local keyB = Vanity.activeSlots[slotB]

    if not keyA and not keyB then
        Vanity.echo(string.format("%sBoth Slot %d and Slot %d are empty.<reset>", c.warning, slotA, slotB))
        return
    end

    if keyA then
        local reqB = Vanity.slotBindings[slotB]
        local catA = Vanity.phrases[keyA].subject
        if reqB and reqB ~= catA then
            Vanity.echo(string.format("%sCannot move! Moving [%s] to Slot %d violates its binding to category '%s'.<reset>", 
                c.error, keyA, slotB, reqB))
            return
        end
    end

    if keyB then
        local reqA = Vanity.slotBindings[slotA]
        local catB = Vanity.phrases[keyB].subject
        if reqA and reqA ~= catB then
            Vanity.echo(string.format("%sCannot move! Moving [%s] to Slot %d violates its binding to category '%s'.<reset>", 
                c.error, keyB, slotA, reqA))
            return
        end
    end

    Vanity.activeSlots[slotA] = keyB
    Vanity.activeSlots[slotB] = keyA
    Vanity.save()

    Vanity.echo(string.format("%sMoved/Swapped the contents of Slot %s%d%s and Slot %s%d%s.<reset>", 
        c.text, c.highlight, slotA, c.text, c.highlight, slotB, c.text))

    if Vanity.config.mode == "complex" then
        Vanity.previewComplexDescription()
    end
end

function Vanity.buildComplexDescription()
    local parts = {}
    local maxSlot = 0
    for k, _ in pairs(Vanity.activeSlots) do
        if k > maxSlot then maxSlot = k end
    end
    
    for i = 1, maxSlot do
        local phraseKey = Vanity.activeSlots[i]
        if phraseKey and Vanity.phrases[phraseKey] then
            table.insert(parts, Vanity.phrases[phraseKey].text)
        end
    end
    
    return Vanity.smartConcat(parts)
end

function Vanity.previewComplexDescription()
    local c = Vanity.config.colors
    local combined = Vanity.buildComplexDescription()
    
    if combined == "" then
        Vanity.echo(string.format("%sYour complex description is currently empty. Assign phrases to slots first!<reset>", c.error))
        return
    end
    
    Vanity.echo(string.format("%sCurrent Complex Description Preview:<reset>", c.highlight))
    cecho(string.format("%s%s<reset>\n", c.text, combined))
    Vanity.checkStyle(combined) 
end

function Vanity.useComplexDescription()
    local c = Vanity.config.colors
    if Vanity.config.mode ~= "complex" then
        Vanity.echo(string.format("%sYou are not in complex mode! Type %svanity mode complex%s to switch.<reset>", c.error, c.highlight, c.error))
        return
    end
    
    local finalContent = Vanity.buildComplexDescription()
    
    if finalContent == "" then
        Vanity.echo(string.format("%sCannot apply an empty description. Set some slots first!<reset>", c.error))
        return
    end
    
    if Vanity.addon.enabled and Vanity.addon.text ~= "" then
        finalContent = finalContent .. " " .. Vanity.addon.text
    end
    
    local length = finalContent:len()
    local max = Vanity.config.limits.main
    
    if length > max then
        Vanity.echo(string.format("%sERROR: Compiled description is %d chars. The Achaea limit is %d!<reset>", c.error, length, max))
        return
    elseif length > (max - 100) then
        Vanity.echo(string.format("%sWARNING: Compiled description is %d chars. You are very close to the %d limit!<reset>", c.warning, length, max))
    end
    
    Vanity.currentDescription = "[Complex]"
    
    Vanity.gagEcho()
    send("DESCRIBE SELF " .. finalContent)
    
    local addonMsg = (Vanity.addon.enabled and Vanity.addon.text ~= "") and " (with add-on)" or ""
    Vanity.echo(string.format("%sApplied compiled complex description%s.<reset>", c.text, addonMsg))
end

function Vanity.listPhrases()
    local c = Vanity.config.colors
    cecho(string.format("\n%s=======================================================================<reset>", c.border))
    cecho(string.format("\n%s                        V A N I T Y   P H R A S E S                    <reset>", c.border))
    cecho(string.format("\n%s=======================================================================<reset>\n", c.border))

    local categorized = {}
    local count = 0
    
    for compositeKey, data in pairs(Vanity.phrases) do
        local sub = data.subject or "general"
        if not categorized[sub] then categorized[sub] = {} end
        categorized[sub][data.variant] = data.text
        count = count + 1
    end

    if count == 0 then
        cecho(string.format("\n  %sNo phrases saved yet. Use %svanity phrase add <subject> <variant> <text>%s to create one.<reset>\n", c.text, c.highlight, c.text))
    else
        for subject, variants in pairs(categorized) do
            cecho(string.format("\n%s--[ %s%s%s ]---------------------------------------------------------------<reset>\n", c.border, c.highlight, subject:upper(), c.border))
            for variant, text in pairs(variants) do
                cecho("  ")
                local editCmd = string.format([[clearCmdLine() appendCmdLine("vanity phrase add %s %s %s")]], subject, variant, text:gsub('"', '\\"'))
                cechoLink(string.format("%s[%s]<reset>", c.highlight, variant), editCmd, "Click to edit this phrase variant", true)
                cecho(string.format("   %s%s<reset>\n", c.text, text))
            end
        end
    end
    cecho(string.format("\n%s=======================================================================<reset>\n", c.border))
end

-- =========================================================================
-- Pose Features
-- =========================================================================
function Vanity.validatePose(text)
    local c = Vanity.config.colors
    if not string.find(text, "%^") then
        Vanity.echo(string.format("%sERROR: A pose must include a '^' character to represent your name.<reset>", c.error))
        return false
    end
    if string.len(text) > Vanity.config.limits.pose then
        Vanity.echo(string.format("%sERROR: Pose is %d characters. The maximum length is %d.<reset>", c.error, string.len(text), Vanity.config.limits.pose))
        return false
    end
    return true
end

function Vanity.addPose(keyword, text)
    keyword = keyword:lower()
    local c = Vanity.config.colors
    if Vanity.poses[keyword] then
        Vanity.echo(string.format("%sPose keyword '%s' already exists! Use %svanity pose update%s instead.<reset>", c.error, keyword, c.highlight, c.error))
        return
    end
    if Vanity.validatePose(text) then
        Vanity.poses[keyword] = text
        Vanity.save()
        Vanity.echo(string.format("%sPose [%s%s%s] saved successfully.<reset>", c.text, c.highlight, keyword, c.text))
    end
end

function Vanity.updatePose(keyword, text)
    keyword = keyword:lower()
    local c = Vanity.config.colors
    if not Vanity.poses[keyword] then
        Vanity.echo(string.format("%sPose keyword '%s' not found! Use %svanity pose add%s instead.<reset>", c.error, keyword, c.highlight, c.error))
        return
    end
    if Vanity.validatePose(text) then
        Vanity.poses[keyword] = text
        Vanity.save()
        Vanity.echo(string.format("%sPose [%s%s%s] updated successfully.<reset>", c.text, c.highlight, keyword, c.text))
    end
end

function Vanity.usePose(keyword, isTemp)
    local c = Vanity.config.colors
    if not Vanity.hasPoses or Vanity.disablePoses then
        Vanity.echo(string.format("%sPose system is unavailable until level 50.<reset>", c.error))
        return
    end
    
    keyword = keyword:lower()
    if not Vanity.poses[keyword] then
        Vanity.echo(string.format("%sPose keyword '%s' not found.<reset>", c.error, keyword))
        return
    end
    
    local text = Vanity.poses[keyword]
    local command = isTemp and "TPOSE " or "POSE "
    local pType = isTemp and "TPOSE" or "POSE"
    
    send(command .. text)
    Vanity.currentPose = { type = pType, text = text }
    Vanity.save()
    Vanity.echo(string.format("%sApplied %s [%s%s%s]: %s<reset>", c.text, pType, c.highlight, keyword, c.text, text))
end

function Vanity.clearPose()
    local c = Vanity.config.colors
    if not Vanity.hasPoses or Vanity.disablePoses then
        Vanity.echo(string.format("%sPose system is unavailable until level 50.<reset>", c.error))
        return
    end
    
    send("UNPOSE")
    Vanity.currentPose = { type = "None", text = "Not set" }
    Vanity.save()
    Vanity.echo(string.format("%sPose cleared.<reset>", c.text))
end

function Vanity.deletePose(keyword)
    keyword = keyword:lower()
    local c = Vanity.config.colors
    if Vanity.poses[keyword] then
        Vanity.poses[keyword] = nil
        Vanity.save()
        Vanity.echo(string.format("%sPose [%s%s%s] deleted.<reset>", c.text, c.highlight, keyword, c.text))
    else
        Vanity.echo(string.format("%sPose keyword '%s' not found.<reset>", c.error, keyword))
    end
end

-- =========================================================================
-- Voice & Accent Features
-- =========================================================================
function Vanity.addVocal(vType, keyword, text)
    keyword = keyword:lower()
    vType = vType:lower()
    local targetTable = (vType == "voice") and Vanity.voices or Vanity.accents
    local c = Vanity.config.colors

    if targetTable[keyword] then
        Vanity.echo(string.format("%s%s keyword '%s' already exists! Use %svanity %s update%s instead.<reset>", c.error, vType:gsub("^%l", string.upper), keyword, c.highlight, vType, c.error))
        return
    end
    
    targetTable[keyword] = text
    Vanity.save()
    Vanity.echo(string.format("%s%s [%s%s%s] saved successfully.<reset>", c.text, vType:gsub("^%l", string.upper), c.highlight, keyword, c.text))
end

function Vanity.updateVocal(vType, keyword, text)
    keyword = keyword:lower()
    vType = vType:lower()
    local targetTable = (vType == "voice") and Vanity.voices or Vanity.accents
    local c = Vanity.config.colors

    if not targetTable[keyword] then
        Vanity.echo(string.format("%s%s keyword '%s' not found! Use %svanity %s add%s instead.<reset>", c.error, vType:gsub("^%l", string.upper), keyword, c.highlight, vType, c.error))
        return
    end
    
    targetTable[keyword] = text
    Vanity.save()
    Vanity.echo(string.format("%s%s [%s%s%s] updated successfully.<reset>", c.text, vType:gsub("^%l", string.upper), c.highlight, keyword, c.text))
end

function Vanity.useVocal(vType, keyword)
    keyword = keyword:lower()
    vType = vType:lower()
    local targetTable = (vType == "voice") and Vanity.voices or Vanity.accents
    local c = Vanity.config.colors

    if not targetTable[keyword] then
        Vanity.echo(string.format("%s%s keyword '%s' not found.<reset>", c.error, vType:gsub("^%l", string.upper), keyword))
        return
    end
    
    local text = targetTable[keyword]
    send("SET " .. vType:upper() .. " " .. text)
    
    -- Mutually exclusive assignment
    if vType == "voice" then
        Vanity.currentVoice = text
        Vanity.currentAccent = "None"
    else
        Vanity.currentAccent = text
        Vanity.currentVoice = "None"
    end
    
    Vanity.save()
    Vanity.echo(string.format("%sApplied %s [%s%s%s]: %s<reset>", c.text, vType:gsub("^%l", string.upper), c.highlight, keyword, c.text, text))
end

function Vanity.clearVocal(vType)
    vType = vType:lower()
    local c = Vanity.config.colors
    send("SET " .. vType:upper() .. " NONE")
    
    -- Clearing one effectively clears both in Achaea
    Vanity.currentVoice = "None"
    Vanity.currentAccent = "None"
    
    Vanity.save()
    Vanity.echo(string.format("%s%s cleared.<reset>", c.text, vType:gsub("^%l", string.upper)))
end

function Vanity.deleteVocal(vType, keyword)
    keyword = keyword:lower()
    vType = vType:lower()
    local targetTable = (vType == "voice") and Vanity.voices or Vanity.accents
    local c = Vanity.config.colors

    if targetTable[keyword] then
        targetTable[keyword] = nil
        Vanity.save()
        Vanity.echo(string.format("%s%s [%s%s%s] deleted.<reset>", c.text, vType:gsub("^%l", string.upper), c.highlight, keyword, c.text))
    else
        Vanity.echo(string.format("%s%s keyword '%s' not found.<reset>", c.error, vType:gsub("^%l", string.upper), keyword))
    end
end

function Vanity.listVocals(vType)
    vType = vType:lower()
    local targetTable = (vType == "voice") and Vanity.voices or Vanity.accents
    local currentActive = (vType == "voice") and Vanity.currentVoice or Vanity.currentAccent
    local title = (vType == "voice") and "V O I C E S" or "A C C E N T S"
    local c = Vanity.config.colors

    cecho(string.format("\n%s=======================================================================<reset>", c.border))
    cecho(string.format("\n%s                        V A N I T Y   %s                      <reset>", c.border, title))
    cecho(string.format("\n%s=======================================================================<reset>\n", c.border))

    local count = 0
    local maxKeyLen = 10
    for k, _ in pairs(targetTable) do
        if #k > maxKeyLen then maxKeyLen = #k end
    end

    for keyword, text in pairs(targetTable) do
        local keyPad = keyword .. string.rep(" ", maxKeyLen - #keyword)
        local isActive = (currentActive == text) and string.format(" %s[Active]<reset>", c.highlight) or ""
        cecho("  ")
        cechoLink(string.format("%s[%s]<reset>", c.highlight, keyPad), string.format([[Vanity.useVocal("%s", "%s")]], vType, keyword), "Click to activate this " .. vType, true)
        cecho(string.format(" %s: %s%s%s\n", c.prefix, c.text, text, isActive))
        count = count + 1
    end

    if count == 0 then
        cecho(string.format("\n  %sNo %ss saved yet. Use %svanity %s add <keyword> <text>%s to create one.<reset>\n", c.text, vType, c.highlight, vType, c.text))
    end
    cecho(string.format("\n%s=======================================================================<reset>\n", c.border))
end

-- =========================================================================
-- Element Features
-- =========================================================================
function Vanity.updateElement(elemType, text)
    elemType = elemType:upper()
    local c = Vanity.config.colors
    local validTypes = {HAIR=true, BALD=true, EYES=true, COMPLEXION=true, HEIGHT=true, BUILD=true}
    
    if not validTypes[elemType] then
        Vanity.echo(string.format("%sInvalid element. Use HAIR, BALD, EYES, COMPLEXION, HEIGHT, or BUILD.<reset>", c.error))
        return
    end
    
    if elemType == "BALD" then
        Vanity.elements["HAIR"] = "bald"
        Vanity.save()
        Vanity.gagEcho()
        send("DESCRIBE SELF BALD")
        Vanity.echo(string.format("%sElement %sHair%s set to %sBald%s and sent to Achaea.<reset>", c.text, c.highlight, c.text, c.highlight, c.text))
        return
    end
    
    if text:len() > Vanity.config.limits.element then
        Vanity.echo(string.format("%sElement text is too long! Max %d characters. You entered %d.<reset>", c.error, Vanity.config.limits.element, text:len()))
        return
    end
    
    Vanity.elements[elemType] = text
    Vanity.save()
    Vanity.gagEcho()
    send("DESCRIBE SELF " .. elemType .. " " .. text)
    
    local niceName = elemType:lower():gsub("^%l", string.upper)
    Vanity.echo(string.format("%sElement %s%s%s updated and sent to Achaea.<reset>", c.text, c.highlight, niceName, c.text))
end

function Vanity.listElements()
    local c = Vanity.config.colors
    cecho(string.format("\n%s=======================================================================<reset>", c.border))
    cecho(string.format("\n%s                          E L E M E N T S                              <reset>", c.border))
    cecho(string.format("\n%s=======================================================================<reset>\n", c.border))
    
    local elems = {"HEIGHT", "BUILD", "COMPLEXION", "EYES", "HAIR"}
    for _, k in ipairs(elems) do
        local val = Vanity.elements[k] or "Not set"
        local niceName = k:lower():gsub("^%l", string.upper)
        cecho(string.format("%s%-15s<reset> : %s%s<reset>\n", c.highlight, niceName, c.text, val))
    end
    cecho(string.format("%s=======================================================================<reset>\n", c.border))
end

function Vanity.combineElements(saveKey, saveName)
    local c = Vanity.config.colors
    local order = {"HEIGHT", "BUILD", "COMPLEXION", "EYES", "HAIR"}
    local parts = {}
    
    for _, elem in ipairs(order) do
        if Vanity.elements[elem] and Vanity.elements[elem] ~= "" then
            table.insert(parts, Vanity.elements[elem])
        end
    end
    
    local combined = Vanity.smartConcat(parts)
    
    if combined == "" then
        Vanity.echo(string.format("%sYou have not set any elements to combine yet!<reset>", c.error))
        return
    end
    
    Vanity.echo(string.format("%sExperimental Combined Description:<reset>", c.highlight))
    cecho(string.format("%s%s<reset>\n", c.text, combined))
    
    Vanity.checkStyle(combined)
    
    if saveKey and saveName then
        Vanity.addDescription(saveKey, saveName, combined)
    else
        cecho(string.format("\n%s(Tip: Use '%svanity elem combine <keyword> \"<Name>\"%s' to automatically save this.)<reset>\n", c.warning, c.highlight, c.warning))
    end
end

-- =========================================================================
-- Add-on Features
-- =========================================================================
function Vanity.setAddon(text)
    local c = Vanity.config.colors
    Vanity.addon.text = text
    Vanity.addon.enabled = true
    Vanity.save()
    Vanity.echo(string.format("%sAdd-on string set and <green>ENABLED%s: %s%s<reset>", c.text, c.text, c.highlight, text))
end

function Vanity.toggleAddon()
    local c = Vanity.config.colors
    if Vanity.addon.text == "" then
        Vanity.echo(string.format("%sYou do not have an add-on string set. Use %svanity addon set <text>%s first.<reset>", c.error, c.highlight, c.error))
        return
    end
    
    Vanity.addon.enabled = not Vanity.addon.enabled
    Vanity.save()
    local state = Vanity.addon.enabled and "<green>ENABLED<reset>" or "<red>DISABLED<reset>"
    Vanity.echo(string.format("%sAdd-on string is now %s.", c.text, state))
end

function Vanity.clearAddon()
    local c = Vanity.config.colors
    Vanity.addon.text = ""
    Vanity.addon.enabled = false
    Vanity.save()
    Vanity.echo(string.format("%sAdd-on string cleared.<reset>", c.text))
end

-- =========================================================================
-- Metamorphosis & Morph Features
-- =========================================================================
function Vanity.isMorphKeyword(keyword)
    if not keyword then return false end
    keyword = keyword:lower():match("^%s*(.-)%s*$")
    if keyword == "natural" or keyword == "normal" or keyword == "default" or keyword == "mortal" then
        return false
    end
    if table.contains(Vanity.knownForms, keyword) then return true end
    for form, profile in pairs(Vanity.morphs) do
        if form ~= "natural" and form ~= "normal" and form ~= "default" and form ~= "mortal" then
        if form == keyword then return true end
        if type(profile) == "table" and profile.desc and profile.desc:lower() == keyword then return true end
        if type(profile) == "string" and profile:lower() == keyword then return true end
        end
    end
    return false
end

function Vanity.setNaturalDescription(keyword)
    local c = Vanity.config.colors
    if not keyword or keyword == "" or keyword == "clear" or keyword == "none" then
        Vanity.naturalDescription = nil
        Vanity.save()
        Vanity.echo(string.format("%sCleared natural description setting.<reset>", c.text))
        return
    end
    keyword = keyword:lower():match("^%s*(.-)%s*$")
    if not Vanity.descriptions[keyword] then
        Vanity.echo(string.format("%sKeyword '%s' not found in saved descriptions.<reset>", c.error, keyword))
        return
    end
    Vanity.naturalDescription = keyword
    Vanity.save()
    Vanity.echo(string.format("%sSet default natural description to [%s%s%s] '%s%s%s'.<reset>",
        c.text, c.highlight, keyword, c.text, c.highlight, Vanity.descriptions[keyword].name, c.text))
end

function Vanity.getMorphProfile(form)
    form = form:lower():trim()
    local profile = Vanity.morphs[form]
    if not profile then
        local defaultVoice = Vanity.voices[form] and form or nil
        local defaultAccent = (not defaultVoice and Vanity.accents[form]) and form or nil
        return { desc = form, pose = form, voice = defaultVoice, accent = defaultAccent }
    end
    if type(profile) == "string" then
        local defaultVoice = Vanity.voices[form] and form or nil
        local defaultAccent = (not defaultVoice and Vanity.accents[form]) and form or nil
        return { desc = profile, pose = form, voice = defaultVoice, accent = defaultAccent }
    end

    local voiceKey = profile.voice
    local accentKey = profile.accent
    if not voiceKey and not accentKey then
        voiceKey = Vanity.voices[form] and form or nil
        accentKey = (not voiceKey and Vanity.accents[form]) and form or nil
    end

    return {
        desc = profile.desc or form,
        pose = profile.pose or form,
        voice = voiceKey,
        accent = accentKey
    }
end

function Vanity.handleMorph(form)
    if not form or form == "" then return end
    form = form:match("^%s*(.-)%s*$"):lower()
    local c = Vanity.config.colors

    Vanity.hasMetamorphosis = true
    Vanity.currentForm = form

    local profile = Vanity.getMorphProfile(form)
    local descKey = profile.desc

    -- 1. Description Handling
    if Vanity.descriptions[descKey] then
        if not Vanity.preMorphDescription or Vanity.isMorphKeyword(Vanity.preMorphDescription) then
            if Vanity.currentDescription and Vanity.currentDescription ~= descKey and not Vanity.isMorphKeyword(Vanity.currentDescription) then
                Vanity.preMorphDescription = Vanity.currentDescription
                Vanity.preMorphMode = Vanity.config.mode
            elseif Vanity.naturalDescription and Vanity.descriptions[Vanity.naturalDescription] then
                Vanity.preMorphDescription = Vanity.naturalDescription
                Vanity.preMorphMode = "standard"
            else
                local candidates = {"normal", "default", "natural", "mortal", "main", "standard"}
                for _, cand in ipairs(candidates) do
                    if Vanity.descriptions[cand] and descKey ~= cand then
                        Vanity.preMorphDescription = cand
                        Vanity.preMorphMode = "standard"
                        break
                    end
                end
            end
        end
        
        Vanity.echo(string.format("%sMorphed into %s%s%s. Applying description [%s%s%s] '%s%s%s'...<reset>",
            c.text, c.highlight, form:gsub("^%l", string.upper), c.text,
            c.highlight, descKey, c.text,
            c.highlight, Vanity.descriptions[descKey].name, c.text))
        
        Vanity.useDescription(descKey)
    else
        Vanity.echo(string.format("%sMorphed into %s%s%s. (No description found for keyword '%s')<reset>",
            c.text, c.highlight, form:gsub("^%l", string.upper), c.text, descKey))
    end

    -- 2. Pose Handling
    local poseKey = profile.pose
    if Vanity.hasPoses and not Vanity.disablePoses and poseKey and poseKey ~= "none" and Vanity.poses[poseKey] then
        if not Vanity.preMorphPose then
            Vanity.preMorphPose = {
                type = Vanity.currentPose.type or "None",
                text = Vanity.currentPose.text or "Not set"
            }
        end
        Vanity.echo(string.format("%sApplying morph pose [%s%s%s]...<reset>", c.text, c.highlight, poseKey, c.text))
        Vanity.usePose(poseKey, false)
    end

    -- 3. Vocal (Voice/Accent) Handling
    local voiceKey = profile.voice
    local accentKey = profile.accent
    if voiceKey and Vanity.voices[voiceKey] then
        if not Vanity.preMorphVoice and not Vanity.preMorphAccent then
            Vanity.preMorphVoice = Vanity.currentVoice
            Vanity.preMorphAccent = Vanity.currentAccent
        end
        Vanity.echo(string.format("%sApplying morph voice [%s%s%s]...<reset>", c.text, c.highlight, voiceKey, c.text))
        Vanity.useVocal("voice", voiceKey)
    elseif accentKey and Vanity.accents[accentKey] then
        if not Vanity.preMorphVoice and not Vanity.preMorphAccent then
            Vanity.preMorphVoice = Vanity.currentVoice
            Vanity.preMorphAccent = Vanity.currentAccent
        end
        Vanity.echo(string.format("%sApplying morph accent [%s%s%s]...<reset>", c.text, c.highlight, accentKey, c.text))
        Vanity.useVocal("accent", accentKey)
    elseif profile.voice and profile.voice ~= "none" then
        Vanity.echo(string.format("%s(Note: Mapped voice keyword '%s' not found in saved voices)<reset>", c.warning, profile.voice))
    elseif profile.accent and profile.accent ~= "none" then
        Vanity.echo(string.format("%s(Note: Mapped accent keyword '%s' not found in saved accents)<reset>", c.warning, profile.accent))
    end
    
    Vanity.save()
end

function Vanity.handleUnmorph()
    local c = Vanity.config.colors
    local previousForm = Vanity.currentForm
    Vanity.currentForm = "None"
    
    if previousForm and previousForm ~= "None" and previousForm ~= "Not set" then
        Vanity.echo(string.format("%sReturned to natural form from %s%s%s.<reset>", c.text, c.highlight, previousForm:gsub("^%l", string.upper), c.text))
    else
        Vanity.echo(string.format("%sReturned to natural form.<reset>", c.text))
    end
    
    local restoreKey = nil
    if Vanity.preMorphDescription and Vanity.descriptions[Vanity.preMorphDescription] and not Vanity.isMorphKeyword(Vanity.preMorphDescription) then
        restoreKey = Vanity.preMorphDescription
    elseif Vanity.naturalDescription and Vanity.descriptions[Vanity.naturalDescription] then
        restoreKey = Vanity.naturalDescription
    else
        local candidates = {"normal", "default", "natural", "mortal", "main", "standard"}
        for _, cand in ipairs(candidates) do
            if Vanity.descriptions[cand] then
                restoreKey = cand
                break
            end
        end
        if not restoreKey then
            local nonMorphs = {}
            for k, _ in pairs(Vanity.descriptions) do
                if not Vanity.isMorphKeyword(k) then
                    table.insert(nonMorphs, k)
                end
            end
            if #nonMorphs == 1 then
                restoreKey = nonMorphs[1]
            end
        end
    end

    if restoreKey and Vanity.descriptions[restoreKey] then
        Vanity.preMorphDescription = nil
        Vanity.preMorphMode = nil
        if not Vanity.naturalDescription then
            Vanity.naturalDescription = restoreKey
        end
        Vanity.echo(string.format("%sRestoring natural description [%s%s%s] '%s%s%s'...<reset>",
            c.text, c.highlight, restoreKey, c.text,
            c.highlight, Vanity.descriptions[restoreKey].name, c.text))
        Vanity.useDescription(restoreKey)
    elseif Vanity.preMorphMode == "complex" and Vanity.config.mode == "complex" then
        Vanity.preMorphDescription = nil
        Vanity.preMorphMode = nil
        Vanity.echo(string.format("%sRestoring complex description...<reset>", c.text))
        Vanity.useComplexDescription()
    else
        Vanity.preMorphDescription = nil
        Vanity.preMorphMode = nil
        Vanity.echo(string.format("%sWARNING: No natural description found to restore. Set one with %svanity natural <keyword>%s.<reset>", c.warning, c.highlight, c.warning))
    end

    -- Restore Pose
    if Vanity.hasPoses and not Vanity.disablePoses and Vanity.preMorphPose then
        local p = Vanity.preMorphPose
        Vanity.preMorphPose = nil
        if (p.type == "POSE" or p.type == "TPOSE") and p.text and p.text ~= "Not set" then
            send(p.type .. " " .. p.text)
            Vanity.currentPose = { type = p.type, text = p.text }
            Vanity.echo(string.format("%sRestored natural pose: %s<reset>", c.text, p.text))
        elseif p.type == "None" or p.text == "Not set" then
            Vanity.clearPose()
        end
    end

    -- Restore Vocal
    if Vanity.preMorphVoice or Vanity.preMorphAccent then
        local oldVoice = Vanity.preMorphVoice
        local oldAccent = Vanity.preMorphAccent
        Vanity.preMorphVoice = nil
        Vanity.preMorphAccent = nil

        if oldVoice and oldVoice ~= "None" and oldVoice ~= "" then
            send("SET VOICE " .. oldVoice)
            Vanity.currentVoice = oldVoice
            Vanity.currentAccent = "None"
            Vanity.echo(string.format("%sRestored natural voice: %s<reset>", c.text, oldVoice))
        elseif oldAccent and oldAccent ~= "None" and oldAccent ~= "" then
            send("SET ACCENT " .. oldAccent)
            Vanity.currentAccent = oldAccent
            Vanity.currentVoice = "None"
            Vanity.echo(string.format("%sRestored natural accent: %s<reset>", c.text, oldAccent))
        else
            Vanity.clearVocal("voice")
        end
    end
    
    Vanity.save()
end

function Vanity.mapMorph(form, targetType, keyword)
    form = form:match("^%s*(.-)%s*$"):lower()
    local c = Vanity.config.colors
    
    if form == "natural" or form == "normal" or form == "default" or form == "mortal" then
        local key = keyword or targetType or form
        if key == form and Vanity.currentDescription and not Vanity.isMorphKeyword(Vanity.currentDescription) then
            key = Vanity.currentDescription
        end
        Vanity.echo(string.format("%s'%s' is your natural mortal form, not an animal morph! Setting your natural description to [%s%s%s] instead.<reset>",
            c.warning, form:gsub("^%l", string.upper), c.highlight, key, c.warning))
        Vanity.setNaturalDescription(key)
        return
    end

    if not keyword then
        keyword = targetType
        targetType = "desc"
    end

    targetType = targetType:lower()
    if targetType == "description" then targetType = "desc" end
    keyword = keyword:lower():match("^%s*(.-)%s*$")

    local validTypes = { desc = true, pose = true, voice = true, accent = true }
    if not validTypes[targetType] then
        Vanity.echo(string.format("%sInvalid target type '%s'. Use 'desc', 'pose', 'voice', or 'accent'.<reset>", c.error, targetType))
        return
    end

    Vanity.morphs[form] = Vanity.morphs[form] or {}
    if type(Vanity.morphs[form]) == "string" then
        Vanity.morphs[form] = { desc = Vanity.morphs[form] }
    end

    if keyword == "clear" then
        Vanity.morphs[form][targetType] = nil
        Vanity.save()
        Vanity.echo(string.format("%sCleared %s mapping for %s%s%s.<reset>", c.text, targetType:upper(), c.highlight, form:gsub("^%l", string.upper), c.text))
        return
    end

    -- In Achaea, voices and accents are mutually exclusive; mapping one clears the other
    if targetType == "voice" then
        Vanity.morphs[form].accent = nil
    elseif targetType == "accent" then
        Vanity.morphs[form].voice = nil
    end

    Vanity.morphs[form][targetType] = keyword
    Vanity.save()

    local nameInfo = ""
    if targetType == "desc" then
        nameInfo = Vanity.descriptions[keyword] and string.format(" ('%s')", Vanity.descriptions[keyword].name) or string.format(" %s(Warning: description keyword '%s' not found yet)<reset>", c.warning, keyword)
    elseif targetType == "pose" then
        nameInfo = Vanity.poses[keyword] and string.format(" (\"%s\")", Vanity.poses[keyword]) or string.format(" %s(Warning: pose keyword '%s' not found yet)<reset>", c.warning, keyword)
    elseif targetType == "voice" then
        nameInfo = Vanity.voices[keyword] and string.format(" (\"%s\")", Vanity.voices[keyword]) or string.format(" %s(Warning: voice keyword '%s' not found yet)<reset>", c.warning, keyword)
    elseif targetType == "accent" then
        nameInfo = Vanity.accents[keyword] and string.format(" (\"%s\")", Vanity.accents[keyword]) or string.format(" %s(Warning: accent keyword '%s' not found yet)<reset>", c.warning, keyword)
    end

    Vanity.echo(string.format("%sMapped %s%s%s %s -> [%s%s%s]%s.<reset>",
        c.highlight, form:gsub("^%l", string.upper), c.text, targetType:upper(), c.highlight, keyword, c.text, nameInfo))
end

function Vanity.unmapMorph(form, targetType)
    form = form:match("^%s*(.-)%s*$"):lower()
    targetType = targetType and targetType:lower():match("^%s*(.-)%s*$") or "all"
    if targetType == "" then targetType = "all" end
    if targetType == "description" then targetType = "desc" end
    local c = Vanity.config.colors
    
    if not Vanity.morphs[form] then
        Vanity.echo(string.format("%sNo custom mapping found for form '%s'.<reset>", c.error, form))
        return
    end

    if targetType == "all" then
        Vanity.morphs[form] = nil
        Vanity.save()
        Vanity.echo(string.format("%sRemoved custom mapping for form '%s%s%s'. It will now default to keyword '%s'.<reset>", c.text, c.highlight, form:gsub("^%l", string.upper), c.text, form))
    elseif targetType == "vocal" then
        if type(Vanity.morphs[form]) == "table" then
            Vanity.morphs[form].voice = nil
            Vanity.morphs[form].accent = nil
            Vanity.save()
            Vanity.echo(string.format("%sCleared vocal (voice/accent) mapping for form '%s%s%s'.<reset>", c.text, c.highlight, form:gsub("^%l", string.upper), c.text))
        end
    elseif type(Vanity.morphs[form]) == "table" and Vanity.morphs[form][targetType] then
        Vanity.morphs[form][targetType] = nil
        Vanity.save()
        Vanity.echo(string.format("%sRemoved %s mapping for form '%s%s%s'.<reset>", c.text, targetType:upper(), c.highlight, form:gsub("^%l", string.upper), c.text))
    else
        Vanity.echo(string.format("%sNo %s mapping found for form '%s'.<reset>", c.error, targetType, form))
    end
end

function Vanity.listMorphs()
    local c = Vanity.config.colors
    cecho(string.format("\n%s================================================================================<reset>", c.border))
    cecho(string.format("\n%s                      M E T A M O R P H O S I S   F O R M S                     <reset>", c.border))
    cecho(string.format("\n%s================================================================================<reset>\n", c.border))

    local formsList = {}
    local seen = {}
    for _, f in ipairs(Vanity.knownForms) do
        table.insert(formsList, f)
        seen[f] = true
    end
    for f, _ in pairs(Vanity.morphs) do
        if not seen[f] then table.insert(formsList, f) end
    end
    table.sort(formsList)

    cecho(string.format("  %s%-12s %-20s %-20s %-20s<reset>\n", c.prefix, "FORM", "DESCRIPTION", "POSE", "VOCAL"))
    cecho(string.format("  %s------------------------------------------------------------------------------<reset>\n", c.border))

    for _, form in ipairs(formsList) do
        local prof = Vanity.getMorphProfile(form)
        local rawDesc = (type(Vanity.morphs[form]) == "table" and Vanity.morphs[form].desc) or (type(Vanity.morphs[form]) == "string" and Vanity.morphs[form])
        local descStatus = string.format("%s-%s", c.border, c.text)
        if Vanity.descriptions[prof.desc] then
            descStatus = string.format("%s[%s]<reset>", c.highlight, prof.desc)
        elseif rawDesc then
            descStatus = string.format("%s[%s?]<reset>", c.warning, rawDesc)
        end

        local rawPose = (type(Vanity.morphs[form]) == "table" and Vanity.morphs[form].pose)
        local poseStatus = string.format("%s-%s", c.border, c.text)
        if rawPose == "none" then
            poseStatus = string.format("%s[None]<reset>", c.text)
        elseif Vanity.poses[prof.pose] then
            poseStatus = string.format("%s[%s]<reset>", c.highlight, prof.pose)
        elseif rawPose then
            poseStatus = string.format("%s[%s?]<reset>", c.warning, rawPose)
        end

        local vocalStatus = string.format("%s-%s", c.border, c.text)
        if prof.voice and Vanity.voices[prof.voice] then
            vocalStatus = string.format("%s[V:%s]<reset>", c.highlight, prof.voice)
        elseif prof.accent and Vanity.accents[prof.accent] then
            vocalStatus = string.format("%s[A:%s]<reset>", c.highlight, prof.accent)
        elseif prof.voice then
            vocalStatus = string.format("%s[V:%s?]<reset>", c.warning, prof.voice)
        elseif prof.accent then
            vocalStatus = string.format("%s[A:%s?]<reset>", c.warning, prof.accent)
        end

        cecho(string.format("  %s%-12s<reset> %-29s %-29s %-29s\n",
            c.text, form:gsub("^%l", string.upper), descStatus, poseStatus, vocalStatus))
    end

    cecho(string.format("\n%sTip: Items marked '-' will match any saved item sharing the animal's name.<reset>\n", c.warning))
    cecho(string.format("%sSyntax: vanity morph map <form> <desc|pose|voice|accent> <keyword><reset>\n", c.warning))
    cecho(string.format("%s        vanity morph unmap <form> [desc|pose|voice|accent]<reset>\n", c.warning))
    cecho(string.format("%s================================================================================<reset>\n", c.border))
end

function Vanity.onSkillGroups()
    if not gmcp or not gmcp.Char or not gmcp.Char.Skills or not gmcp.Char.Skills.Groups then return end
    for _, group in ipairs(gmcp.Char.Skills.Groups) do
        if group.name and group.name:lower() == "metamorphosis" then
            if not Vanity.hasMetamorphosis then
                Vanity.hasMetamorphosis = true
                Vanity.save()
                if Vanity.config.debug then Vanity.echo("Metamorphosis skill detected via GMCP.") end
            end
            break
        end
    end
end

function Vanity.onStatus()
    if not gmcp or not gmcp.Char or not gmcp.Char.Status then return end
    
    if gmcp.Char.Status.level then
        local lvl = tonumber(gmcp.Char.Status.level)
        if lvl then
            Vanity.level = lvl
            local canPose = (lvl >= 50)
            if Vanity.hasPoses ~= canPose then
                Vanity.hasPoses = canPose
                Vanity.save()
                if Vanity.config.debug then
                    Vanity.echo(string.format("Character level %d detected. Poses %s.", lvl, canPose and "enabled" or "disabled"))
                end
            end
        end
    end

    local cls = gmcp.Char.Status.class
    if cls and (cls:lower() == "sentinel" or cls:lower() == "druid") then
        if not Vanity.hasMetamorphosis then
            Vanity.hasMetamorphosis = true
            Vanity.save()
            if Vanity.config.debug then Vanity.echo("Metamorphosis class detected via GMCP: " .. cls) end
        end
    end
end

-- =========================================================================
-- UI: Dashboard & Help Interface
-- =========================================================================
-- =========================================================================
-- UI: Dashboard & Help Interface
-- =========================================================================
function Vanity.showDashboard()
    if not Vanity.hasPoses or Vanity.disablePoses then
        Vanity.drawDashboard()
        return
    end

    if Vanity.syncPosePosTrig then killTrigger(Vanity.syncPosePosTrig) end
    if Vanity.syncPoseNegTrig then killTrigger(Vanity.syncPoseNegTrig) end
    
    Vanity.syncPosePosTrig = tempRegexTrigger("^You are (?:currently )?posing as: (.*)$", function()
        deleteLine()
        local text = matches[2]
        
        if Vanity.currentPose.type == "TPOSE" and Vanity.currentPose.text == text then
            -- Leave as TPOSE locally since SHOW POSE doesn't differentiate between temp and perm
        else
            Vanity.currentPose = { type = "POSE", text = text }
        end
        Vanity.save()
        Vanity.drawDashboard()
        
        if Vanity.syncPoseNegTrig then killTrigger(Vanity.syncPoseNegTrig); Vanity.syncPoseNegTrig = nil end
        if Vanity.syncPoseTimer then killTimer(Vanity.syncPoseTimer); Vanity.syncPoseTimer = nil end
    end, 1)
    
    Vanity.syncPoseNegTrig = tempRegexTrigger("^You are not (?:currently )?posing.*$", function()
        deleteLine()
        Vanity.currentPose = { type = "None", text = "Not set" }
        Vanity.save()
        Vanity.drawDashboard()
        
        if Vanity.syncPosePosTrig then killTrigger(Vanity.syncPosePosTrig); Vanity.syncPosePosTrig = nil end
        if Vanity.syncPoseTimer then killTimer(Vanity.syncPoseTimer); Vanity.syncPoseTimer = nil end
    end, 1)
    
    -- Fallback timer: If Achaea lags or another script gags the output, draw cached dashboard after 1 second
    Vanity.syncPoseTimer = tempTimer(1, function()
        local timedOut = false
        if Vanity.syncPosePosTrig then killTrigger(Vanity.syncPosePosTrig); Vanity.syncPosePosTrig = nil; timedOut = true end
        if Vanity.syncPoseNegTrig then killTrigger(Vanity.syncPoseNegTrig); Vanity.syncPoseNegTrig = nil; timedOut = true end
        if timedOut then Vanity.drawDashboard() end
    end)
    
    send("SHOW POSE", false)
end

function Vanity.drawDashboard()
    local c = Vanity.config.colors
    cecho(string.format("\n%s=======================================================================<reset>", c.border))
    cecho(string.format("\n%s                     V A N I T Y   D A S H B O A R D                   <reset>", c.border))
    cecho(string.format("\n%s=======================================================================<reset>\n", c.border))
    
    -- === 1. Saved Feature Quick Links ===
    cecho("\n  ")
    local dCount = 0; for _ in pairs(Vanity.descriptions) do dCount = dCount + 1 end
    local pCount = 0; for _ in pairs(Vanity.poses) do pCount = pCount + 1 end
    local vCount = 0; for _ in pairs(Vanity.voices) do vCount = vCount + 1 end
    local aCount = 0; for _ in pairs(Vanity.accents) do aCount = aCount + 1 end

    cechoLink(string.format("%s[Saved Descriptions: %d]<reset> ", c.highlight, dCount), [[Vanity.listDescriptions()]], "View saved descriptions", true)
    if Vanity.hasPoses and not Vanity.disablePoses then
        cechoLink(string.format("%s[Saved Poses: %d]<reset> ", c.highlight, pCount), [[clearCmdLine(); appendCmdLine("vanity pose ")]], "Prep pose command", true)
    end
    cechoLink(string.format("%s[Saved Voices: %d]<reset> ", c.highlight, vCount), [[Vanity.listVocals("voice")]], "View saved voices", true)
    cechoLink(string.format("%s[Saved Accents: %d]<reset>", c.highlight, aCount), [[Vanity.listVocals("accent")]], "View saved accents", true)
    if Vanity.hasMetamorphosis then
        local mCount = 0; for _ in pairs(Vanity.morphs) do mCount = mCount + 1 end
        cecho(" ")
        cechoLink(string.format("%s[Morph Maps: %d]<reset>", c.highlight, mCount), [[Vanity.listMorphs()]], "View morph mappings", true)
    end
    cecho("\n")

    -- === 1. Active Roleplay Indicators (Inline) ===
    cecho(string.format("\n%sCurrent Status:<reset>\n", c.prefix))
    
    -- Form (Metamorphosis)
    if Vanity.hasMetamorphosis or (Vanity.currentForm and Vanity.currentForm ~= "None" and Vanity.currentForm ~= "Not set") then
        local isMorphed = (Vanity.currentForm and Vanity.currentForm ~= "None" and Vanity.currentForm ~= "Not set")
        local formDisplay = isMorphed and Vanity.currentForm:gsub("^%l", string.upper) or "Natural"
        cecho(string.format("  %sForm:<reset>   %s%s<reset>", c.prefix, c.highlight, formDisplay))
        if isMorphed then
            cecho(" ")
            cechoLink(string.format("%s[Unmorph]<reset>", c.warning), [[send("unmorph")]], "Click to unmorph", true)
        end
        cecho("\n")
    end
    
    -- Pose
    if Vanity.hasPoses and not Vanity.disablePoses then
        cecho(string.format("  %sPose:<reset>   ", c.prefix))
        if Vanity.currentPose.type == "None" then
            cecho(string.format("%sNone<reset>   ", c.text))
        else
            cecho(string.format("%s[%s]%s %s", c.highlight, Vanity.currentPose.type, c.text, Vanity.currentPose.text))
            local isSaved = false
            for _, v in pairs(Vanity.poses) do if v == Vanity.currentPose.text then isSaved = true break end end
            if not isSaved then
                local safeText = Vanity.currentPose.text:gsub('"', '\\"')
                cecho(" ")
                cechoLink(string.format("%s[Save?]<reset>", c.warning), string.format([[clearCmdLine() appendCmdLine("vanity pose add keyword %s")]], safeText), "Save this pose", true)
            end
            cecho("   ")
        end
    end
    
    -- Vocal (Voice or Accent)
    local vocalIndent = (Vanity.hasPoses and not Vanity.disablePoses) and "" or "  "
    cecho(string.format("%s%sVocal:<reset>  ", vocalIndent, c.prefix))
    if (Vanity.currentVoice == "None" or Vanity.currentVoice == "") and (Vanity.currentAccent == "None" or Vanity.currentAccent == "") then
        cecho(string.format("%sNone<reset>\n", c.text))
    elseif Vanity.currentVoice ~= "None" and Vanity.currentVoice ~= "" then
        cecho(string.format("%s[VOICE]%s %s", c.highlight, c.text, Vanity.currentVoice))
        local isSaved = false
        for _, v in pairs(Vanity.voices) do if v == Vanity.currentVoice then isSaved = true break end end
        if not isSaved then
            local safeText = Vanity.currentVoice:gsub('"', '\\"')
            cecho(" ")
            cechoLink(string.format("%s[Save?]<reset>", c.warning), string.format([[clearCmdLine() appendCmdLine("vanity voice add keyword %s")]], safeText), "Save this voice", true)
        end
        cecho("\n")
    else
        cecho(string.format("%s[ACCENT]%s %s", c.highlight, c.text, Vanity.currentAccent))
        local isSaved = false
        for _, v in pairs(Vanity.accents) do if v == Vanity.currentAccent then isSaved = true break end end
        if not isSaved then
            local safeText = Vanity.currentAccent:gsub('"', '\\"')
            cecho(" ")
            cechoLink(string.format("%s[Save?]<reset>", c.warning), string.format([[clearCmdLine() appendCmdLine("vanity accent add keyword %s")]], safeText), "Save this accent", true)
        end
        cecho("\n")
    end

    -- === 3. Active Description ===
    local modeText = (Vanity.config.mode == "complex") and "Complex Mode" or "Simple Mode"
    cecho(string.format("\n%sDescription (%s):<reset>\n", c.prefix, modeText))

    if Vanity.config.mode == "complex" then
        local maxSlot = 0
        for k, _ in pairs(Vanity.activeSlots) do if k > maxSlot then maxSlot = k end end

        if maxSlot == 0 then
            cecho(string.format("%sNo phrases assigned to slots yet.<reset>\n", c.text))
        else
            for i = 1, maxSlot do
                local phraseKey = Vanity.activeSlots[i]
                local bindTag = Vanity.slotBindings[i] and string.format(" %s(%s)%s", c.warning, Vanity.slotBindings[i]:upper(), c.text) or ""
                
                if phraseKey and Vanity.phrases[phraseKey] then
                    local phraseData = Vanity.phrases[phraseKey]
                    cecho("  ")
                    local editCmd = string.format([[clearCmdLine() appendCmdLine("vanity phrase add %s %s %s")]], phraseData.subject, phraseData.variant, phraseData.text:gsub('"', '\\"'))
                    cechoLink(string.format("%s[Phrase %d]%s", c.highlight, i, c.text), editCmd, "Click to edit this phrase", true)
                    cecho(string.format("%s %-10s   %s%s<reset>\n", bindTag, phraseKey, c.text, phraseData.text))
                else
                    cecho(string.format("%s[Phrase %d]%s%s <Empty><reset>\n", c.highlight, i, c.text, bindTag))
                end
            end
        end
    else
        local activeDescText = "None active"
        if Vanity.currentDescription and Vanity.descriptions[Vanity.currentDescription] then
            local data = Vanity.descriptions[Vanity.currentDescription]
            activeDescText = string.format("[%s%s%s] '%s'", c.highlight, Vanity.currentDescription, c.text, data.name)
        elseif Vanity.currentDescription then
            activeDescText = string.format("[%s%s%s]", c.highlight, Vanity.currentDescription, c.text)
        end
        local naturalText = "None set"
        if Vanity.naturalDescription and Vanity.descriptions[Vanity.naturalDescription] then
            naturalText = string.format("[%s%s%s] '%s'", c.highlight, Vanity.naturalDescription, c.text, Vanity.descriptions[Vanity.naturalDescription].name)
        elseif Vanity.descriptions["natural"] then
            Vanity.naturalDescription = "natural"
            Vanity.save()
            naturalText = string.format("[%s%s%s] '%s'", c.highlight, "natural", c.text, Vanity.descriptions["natural"].name)
        elseif Vanity.descriptions["normal"] then
            Vanity.naturalDescription = "normal"
            Vanity.save()
            naturalText = string.format("[%s%s%s] '%s'", c.highlight, "normal", c.text, Vanity.descriptions["normal"].name)
        end
        cecho(string.format("  %sNatural:%s %s", c.prefix, c.text, naturalText))
        if naturalText == "None set" and Vanity.currentDescription and Vanity.descriptions[Vanity.currentDescription] and not Vanity.isMorphKeyword(Vanity.currentDescription) then
            cecho(" ")
            cechoLink(string.format("%s[Set to Active]<reset>", c.warning), string.format([[Vanity.setNaturalDescription("%s")]], Vanity.currentDescription), "Set natural description to active description", true)
        end
        cecho("\n")
        cecho(string.format("  %sActive:%s %s\n", c.prefix, c.text, activeDescText))
        cecho(string.format("  %sType %svanity list%s to see all saved descriptions.<reset>\n", c.text, c.highlight, c.text))
    end

    -- Add-On String (Inline)
    cecho(string.format("\n%sCurrent Add-on:<reset> ", c.prefix))
    if Vanity.addon.text == "" then
        cecho(string.format("%sNone set.<reset>\n", c.text))
    else
        local status = Vanity.addon.enabled and "<green>[ON]<reset>" or "<red>[OFF]<reset>"
        cecho(string.format("%s %s%s<reset>\n", status, c.text, Vanity.addon.text))
    end

    -- === 4. Detail Descriptions (Elements) ===
    local elems = {"HEIGHT", "BUILD", "COMPLEXION", "EYES", "HAIR"}
    local setElems = {}
    for _, k in ipairs(elems) do
        local val = Vanity.elements[k]
        if val and val ~= "" and val ~= "Not set" then
            local niceName = k:lower():gsub("^%l", string.upper)
            table.insert(setElems, string.format("%s%s<reset>", c.highlight, niceName))
        end
    end

    cecho(string.format("\n%sDescriptive Details Set:<reset> ", c.prefix))
    if #setElems > 0 then
        cecho(table.concat(setElems, c.text .. ", ") .. "\n")
    else
        cecho(string.format("%sNone<reset>\n", c.text))
    end
    
    -- === 5. Footer ===
    cecho(string.format("\nUse: %svanity help<reset> for help with command usage.\n", c.warning))
    cecho(string.format("%s=======================================================================<reset>\n", c.border))
end

function Vanity.showHelp()
    local c = Vanity.config.colors
    cecho(string.format("\n%s=======================================================================<reset>", c.border))
    cecho(string.format("\n%s                        V A N I T Y   H E L P                          <reset>", c.border))
    cecho(string.format("\n%s=======================================================================<reset>\n", c.border))
    
    cecho(string.format("\n%sMain Descriptions:<reset>", c.prefix))
    cecho(string.format("\n  %svanity add <keyword> \"<Name>\" <text><reset>     - Creates a new description.", c.highlight))
    cecho(string.format("\n  %svanity update <keyword> \"<Name>\" <text><reset>  - Updates an existing description.", c.highlight))
    cecho(string.format("\n  %svanity update <keyword> <text><reset>           - Updates text only (keeps Name).", c.highlight))
    cecho(string.format("\n  %svanity copy <old_key> <new_key> \"<Name>\"<reset> - Copies an existing description.", c.highlight))
    cecho(string.format("\n  %svanity use <keyword><reset>                     - Sends description to Achaea.", c.highlight))
    cecho(string.format("\n  %svanity show <keyword><reset>                    - Displays the full text.", c.highlight))
    cecho(string.format("\n  %svanity list<reset>                              - Displays a table of all descriptions.", c.highlight))
    cecho(string.format("\n  %svanity edit <keyword><reset>                    - Loads description into input to edit.", c.highlight))
    cecho(string.format("\n  %svanity delete <keyword> CONFIRM<reset>          - Safely removes a description.", c.highlight))
    cecho(string.format("\n  %svanity natural <keyword><reset>                 - Sets your default mortal/natural description.", c.highlight))
    
    cecho(string.format("\n\n%sPoses (Unlocked at Level 50):<reset>", c.prefix))
    cecho(string.format("\n  %svanity pose add <keyword> <text><reset>         - Saves a new pose.", c.highlight))
    cecho(string.format("\n  %svanity pose update <keyword> <text><reset>      - Updates an existing pose.", c.highlight))
    cecho(string.format("\n  %svanity pose use <keyword><reset>                - Sets a saved pose permanently.", c.highlight))
    cecho(string.format("\n  %svanity tpose use <keyword><reset>               - Sets a saved pose temporarily.", c.highlight))
    cecho(string.format("\n  %svanity pose clear<reset>                        - Removes your active pose.", c.highlight))
    cecho(string.format("\n  %svanity pose delete <keyword><reset>             - Deletes a saved pose.", c.highlight))

    cecho(string.format("\n\n%sVoices and Accents:<reset>", c.prefix))
    cecho(string.format("\n  %svanity voice/accent list<reset>                 - Lists saved voices or accents.", c.highlight))
    cecho(string.format("\n  %svanity voice/accent add <keyword> <text><reset> - Saves a new voice or accent.", c.highlight))
    cecho(string.format("\n  %svanity voice/accent update <key> <text><reset>  - Updates a saved voice or accent.", c.highlight))
    cecho(string.format("\n  %svanity voice/accent use <keyword><reset>        - Sets your voice or accent.", c.highlight))
    cecho(string.format("\n  %svanity voice/accent clear<reset>                - Clears your active voice or accent.", c.highlight))
    cecho(string.format("\n  %svanity voice/accent delete <keyword><reset>     - Deletes a saved voice or accent.", c.highlight))
    cecho(string.format("\n  %s(Note: Replace 'voice/accent' with either 'voice' or 'accent')<reset>", c.warning))

    cecho(string.format("\n\n%sAdd-on Strings:<reset>", c.prefix))
    cecho(string.format("\n  %svanity addon set <text><reset>                  - Sets and enables your add-on string.", c.highlight))
    cecho(string.format("\n  %svanity addon toggle<reset>                      - Toggles your add-on on or off.", c.highlight))
    cecho(string.format("\n  %svanity addon clear<reset>                       - Removes your add-on string.", c.highlight))

    cecho(string.format("\n\n%sElement Descriptions:<reset>", c.prefix))
    cecho(string.format("\n  %svanity elem update <type> <text><reset>         - Sets an element (e.g. HAIR blonde).", c.highlight))
    cecho(string.format("\n  %svanity elem update BALD<reset>                  - Sets your character to bald.", c.highlight))
    cecho(string.format("\n  %svanity elem list<reset>                         - Shows your local saved elements.", c.highlight))
    cecho(string.format("\n  %svanity elem combine <keyword> \"<Name>\"<reset>   - Generates & saves a full desc.", c.highlight))
    
    cecho(string.format("\n\n%sComplex Mode (Phrases):<reset>", c.prefix))
    cecho(string.format("\n  %svanity mode <standard|complex><reset>           - Switches description mode.", c.highlight))
    cecho(string.format("\n  %svanity phrase add <cat> <key> <text><reset>     - Saves a modular phrase.", c.highlight))
    cecho(string.format("\n  %svanity phrase list<reset>                       - Lists all saved phrases.", c.highlight))
    cecho(string.format("\n  %svanity phrase set <num> <key><reset>            - Assigns a phrase to a numeric position.", c.highlight))
    cecho(string.format("\n  %svanity phrase bind <num> <cat><reset>           - Binds a category to a position.", c.highlight))
    cecho(string.format("\n  %svanity phrase unbind <num><reset>               - Unbinds a position.", c.highlight))
    cecho(string.format("\n  %svanity phrase move <num1> <num2><reset>         - Moves/swaps phrases between positions.", c.highlight))
    cecho(string.format("\n  %svanity apply<reset>                             - Applies your complex description.", c.highlight))
    
    cecho(string.format("\n\n%sMetamorphosis & Forms:<reset>", c.prefix))
    cecho(string.format("\n  %svanity morph <form><reset>                      - Sets form and applies its roleplay bundle.", c.highlight))
    cecho(string.format("\n  %svanity morph map <form> <keyword><reset>        - Maps form description keyword.", c.highlight))
    cecho(string.format("\n  %svanity morph map <form> <type> <key><reset>     - Maps desc, pose, voice, or accent.", c.highlight))
    cecho(string.format("\n  %svanity morph unmap <form> [type]<reset>         - Clears mapping for a form.", c.highlight))
    cecho(string.format("\n  %svanity morph list<reset>                        - Lists all custom morph mappings.", c.highlight))
    cecho(string.format("\n  %svanity form<reset>                              - Shows current animal form.", c.highlight))
    cecho(string.format("\n  %svanity unmorph<reset>                           - Clears form and restores natural description.", c.highlight))

    cecho(string.format("\n\n%sUtility:<reset>", c.prefix))
    cecho(string.format("\n  %svanity debug<reset>                             - Toggles hiding of desc. update spam.", c.highlight))

    cecho(string.format("\n\n%s=======================================================================<reset>\n", c.border))
end

-- =========================================================================
-- Command Parser
-- =========================================================================
function Vanity.handleCommand(args)
    local cmd = args:lower()
    
    if cmd == "" then
        Vanity.showDashboard()
    elseif cmd == "help" then
        Vanity.showHelp()
    elseif cmd == "list" then
        Vanity.listDescriptions()
    elseif cmd == "debug" then
        Vanity.config.debug = not Vanity.config.debug
        local state = Vanity.config.debug and "<green>ON<reset>" or "<red>OFF<reset>"
        Vanity.echo("Debug mode is now " .. state)
    elseif cmd == "unmorph" then
        Vanity.handleUnmorph()
    elseif cmd == "natural" then
        if Vanity.naturalDescription and Vanity.descriptions[Vanity.naturalDescription] then
            Vanity.echo(string.format("Default natural description: [%s%s%s] '%s'", Vanity.config.colors.highlight, Vanity.naturalDescription, Vanity.config.colors.text, Vanity.descriptions[Vanity.naturalDescription].name))
        elseif Vanity.currentDescription and Vanity.descriptions[Vanity.currentDescription] and not Vanity.isMorphKeyword(Vanity.currentDescription) then
            Vanity.setNaturalDescription(Vanity.currentDescription)
        else
            Vanity.echo("No natural description set. Use: vanity natural <keyword>")
        end
    elseif cmd == "form" then
        local isMorphed = (Vanity.currentForm and Vanity.currentForm ~= "None" and Vanity.currentForm ~= "Not set")
        local formDisplay = isMorphed and Vanity.currentForm:gsub("^%l", string.upper) or "Natural"
        Vanity.echo(string.format("Current form: %s%s<reset>", Vanity.config.colors.highlight, formDisplay))
    elseif cmd == "morph" or cmd == "morph list" then
        Vanity.listMorphs()
    else
        local firstToken = args:match("^(%S+)")
        local firstLower = firstToken and firstToken:lower() or ""

        -- Friendly intercept for users copying help text literally
        if firstLower == "voice/accent" then
            local rest = args:match("^%S+%s*(.*)$") or ""
            Vanity.echo(string.format("%sPlease choose either %svoice%s or %saccent%s (e.g. %svanity voice %s%s).<reset>",
                Vanity.config.colors.warning,
                Vanity.config.colors.highlight, Vanity.config.colors.warning,
                Vanity.config.colors.highlight, Vanity.config.colors.warning,
                Vanity.config.colors.highlight, rest, Vanity.config.colors.warning))
            return
        elseif firstLower == "voice" or firstLower == "accent" then
            local vType = firstLower
            local vAction, vRest = string.match(args, "^%S+%s+(%S+)%s*(.*)$")
            vAction = vAction and vAction:lower() or ""

            if vAction == "add" then
                local k, t = string.match(vRest, "^([%w%-_]+)%s+(.+)$")
                if k and t then Vanity.addVocal(vType, k, t)
                else Vanity.echo(string.format("%sUsage: vanity %s add <keyword> <text><reset>", Vanity.config.colors.error, vType)) end
            elseif vAction == "update" then
                local k, t = string.match(vRest, "^([%w%-_]+)%s+(.+)$")
                if k and t then Vanity.updateVocal(vType, k, t)
                else Vanity.echo(string.format("%sUsage: vanity %s update <keyword> <text><reset>", Vanity.config.colors.error, vType)) end
            elseif vAction == "use" then
                local k = string.match(vRest, "^([%w%-_]+)$")
                if k then Vanity.useVocal(vType, k)
                else Vanity.echo(string.format("%sUsage: vanity %s use <keyword><reset>", Vanity.config.colors.error, vType)) end
            elseif vAction == "delete" or vAction == "del" then
                local k = string.match(vRest, "^([%w%-_]+)$")
                if k then Vanity.deleteVocal(vType, k)
                else Vanity.echo(string.format("%sUsage: vanity %s delete <keyword><reset>", Vanity.config.colors.error, vType)) end
            elseif vAction == "clear" then
                Vanity.clearVocal(vType)
            elseif vAction == "list" or vAction == "" then
                Vanity.listVocals(vType)
            else
                Vanity.echo(string.format("%sUnknown %s action '%s'. Use add, update, use, clear, delete, or list.<reset>", Vanity.config.colors.error, vType, vAction))
            end
            return
        end

        -- Poses
        local poseAddKey, poseAddText = string.match(args, "^[Pp][Oo][Ss][Ee]%s+[Aa][Dd][Dd]%s+(%w+)%s+(.+)$")
        local poseUpdKey, poseUpdText = string.match(args, "^[Pp][Oo][Ss][Ee]%s+[Uu][Pp][Dd][Aa][Tt][Ee]%s+(%w+)%s+(.+)$")
        local poseUseKey = string.match(args, "^[Pp][Oo][Ss][Ee]%s+[Uu][Ss][Ee]%s+(%w+)$")
        local tposeUseKey = string.match(args, "^[Tt][Pp][Oo][Ss][Ee]%s+[Uu][Ss][Ee]%s+(%w+)$")
        local poseClear = string.match(args, "^[Pp][Oo][Ss][Ee]%s+[Cc][Ll][Ee][Aa][Rr]$")
        local poseDelKey = string.match(args, "^[Pp][Oo][Ss][Ee]%s+[Dd][Ee][Ll][Ee][Tt][Ee]%s+(%w+)$")
        
        -- Add-ons
        local addonSet = string.match(args, "^[Aa][Dd][Dd][Oo][Nn]%s+[Ss][Ee][Tt]%s+(.+)$")
        local addonToggle = string.match(args, "^[Aa][Dd][Dd][Oo][Nn]%s+[Tt][Oo][Gg][Gg][Ll][Ee]%s*$")
        local addonClear = string.match(args, "^[Aa][Dd][Dd][Oo][Nn]%s+[Cc][Ll][Ee][Aa][Rr]%s*$")

        -- Elements
        local elemUpdateType, elemUpdateText = string.match(args, "^[Ee][Ll][Ee][Mm]%s+[Uu][Pp][Dd][Aa][Tt][Ee]%s+(%a+)%s*(.*)$")
        local elemCombineAll = string.match(args, "^[Ee][Ll][Ee][Mm]%s+[Cc][Oo][Mm][Bb][Ii][Nn][Ee]%s*(.*)$")

        -- Standard Descriptions
        local addKey, addName, addContent = string.match(args, "^[Aa][Dd][Dd]%s+(%w+)%s+\"([^\"]+)\"%s+(.+)$")
        local updKeyName, updName, updContentName = string.match(args, "^[Uu][Pp][Dd][Aa][Tt][Ee]%s+(%w+)%s+\"([^\"]+)\"%s+(.+)$")
        local updKey, updContent = string.match(args, "^[Uu][Pp][Dd][Aa][Tt][Ee]%s+(%w+)%s+(.+)$")
        local copyOld, copyNew, copyName = string.match(args, "^[Cc][Oo][Pp][Yy]%s+(%w+)%s+(%w+)%s+\"([^\"]+)\"$")
        local useKey = string.match(args, "^[Uu][Ss][Ee]%s+(%w+)$")
        local showKey = string.match(args, "^[Ss][Hh][Oo][Ww]%s+(%w+)$")
        local delKey, delConfirm = string.match(args, "^[Dd][Ee][Ll][Ee][Tt][Ee]%s+(%w+)%s*(.*)$")
        local editKey = string.match(args, "^[Ee][Dd][Ii][Tt]%s+(%w+)$")
        local naturalKey = string.match(args, "^[Nn][Aa][Tt][Uu][Rr][Aa][Ll]%s+(?:[Ss][Ee][Tt]%s+)?([%w%-_]+)$")
        
        -- Complex Mode (Phrases & Subjects/Variants)
        local modeSet = string.match(args, "^[Mm][Oo][Dd][Ee]%s+(%w+)$")
        local phraseAddSubj, phraseAddVar, phraseAddText = string.match(args, "^[Pp][Hh][Rr][Aa][Ss][Ee]%s+[Aa][Dd][Dd]%s+([%w%-]+)%s+([%w%-]+)%s+(.+)$")
        local phraseList = string.match(args, "^[Pp][Hh][Rr][Aa][Ss][Ee]%s+[Ll][Ii][Ss][Tt]$")
        local phraseBindNum, phraseBindSubj = string.match(args, "^[Pp][Hh][Rr][Aa][Ss][Ee]%s+[Bb][Ii][Nn][Dd]%s+(%d+)%s+([%w%-]+)$")
        local phraseUnbindNum = string.match(args, "^[Pp][Hh][Rr][Aa][Ss][Ee]%s+[Uu][Nn][Bb][Ii][Nn][Dd]%s+(%d+)$")
        local phraseSetNum, phraseSetKey = string.match(args, "^[Pp][Hh][Rr][Aa][Ss][Ee]%s+[Ss][Ee][Tt]%s+(%d+)%s+([%w%-:]+)$")
        local phraseSwapA, phraseSwapB = string.match(args, "^[Pp][Hh][Rr][Aa][Ss][Ee]%s+[Mm][Oo][Vv][Ee]%s+(%d+)%s+(%d+)$")
        if not phraseSwapA then 
            phraseSwapA, phraseSwapB = string.match(args, "^[Pp][Hh][Rr][Aa][Ss][Ee]%s+[Ss][Ww][Aa][Pp]%s+(%d+)%s+(%d+)$")
        end
        local applyComplex = string.match(args, "^[Aa][Pp][Pp][Ll][Yy]$")
        
        -- Morphs
        local morphMapForm3, morphMapType3, morphMapKey3 = string.match(args, "^[Mm][Oo][Rr][Pp][Hh]%s+[Mm][Aa][Pp]%s+([%w%-_]+)%s+(%a+)%s+([%w%-_]+)$")
        local morphMapForm, morphMapKey = string.match(args, "^[Mm][Oo][Rr][Pp][Hh]%s+[Mm][Aa][Pp]%s+([%w%-_]+)%s+([%w%-_]+)$")
        local morphUnmapForm, morphUnmapTarget = string.match(args, "^[Mm][Oo][Rr][Pp][Hh]%s+[Uu][Nn][Mm][Aa][Pp]%s+([%w%-_]+)%s*(%a*)$")
        local morphList = string.match(args, "^[Mm][Oo][Rr][Pp][Hh]%s+[Ll][Ii][Ss][Tt]$")
        local morphManualForm = string.match(args, "^[Mm][Oo][Rr][Pp][Hh]%s+([%w%-_]+)$")
        local formManualForm = string.match(args, "^[Ff][Oo][Rr][Mm]%s+([%w%-_]+)$")

        -- Route execution
        if poseAddKey then Vanity.addPose(poseAddKey, poseAddText)
        elseif poseUpdKey then Vanity.updatePose(poseUpdKey, poseUpdText)
        elseif poseUseKey then
            if not Vanity.hasPoses or Vanity.disablePoses then
                Vanity.echo(string.format("%sPose system is unavailable until level 50.<reset>", Vanity.config.colors.error))
            else
                Vanity.usePose(poseUseKey, false)
            end
        elseif tposeUseKey then
            if not Vanity.hasPoses or Vanity.disablePoses then
                Vanity.echo(string.format("%sPose system is unavailable until level 50.<reset>", Vanity.config.colors.error))
            else
                Vanity.usePose(tposeUseKey, true)
            end
        elseif poseClear then
            if not Vanity.hasPoses or Vanity.disablePoses then
                Vanity.echo(string.format("%sPose system is unavailable until level 50.<reset>", Vanity.config.colors.error))
            else
                Vanity.clearPose()
            end
        elseif poseDelKey then Vanity.deletePose(poseDelKey)
        
        elseif addonSet then Vanity.setAddon(addonSet)
        elseif addonToggle then Vanity.toggleAddon()
        elseif addonClear then Vanity.clearAddon()
        
        elseif elemUpdateType then Vanity.updateElement(elemUpdateType, elemUpdateText)
        elseif elemCombineAll then
            local combKey, combName = string.match(elemCombineAll, "^(%w+)%s+\"([^\"]+)\"$")
            Vanity.combineElements(combKey, combName)
            
        elseif addKey then Vanity.addDescription(addKey, addName, addContent)
        elseif updKeyName then Vanity.updateDescription(updKeyName, updName, updContentName)
        elseif updKey then Vanity.updateDescription(updKey, nil, updContent)
        elseif copyOld then Vanity.copyDescription(copyOld, copyNew, copyName)
        elseif useKey then Vanity.useDescription(useKey)
        elseif showKey then Vanity.showDescription(showKey)
        elseif editKey then Vanity.editDescription(editKey)
        elseif delKey then Vanity.deleteDescription(delKey, delConfirm)
        elseif naturalKey then Vanity.setNaturalDescription(naturalKey)
            
        elseif modeSet then Vanity.setMode(modeSet)
        elseif phraseAddSubj then Vanity.addPhrase(phraseAddSubj, phraseAddVar, phraseAddText)
        elseif phraseList then Vanity.listPhrases()
        elseif phraseBindNum then Vanity.bindSlot(phraseBindNum, phraseBindSubj)
        elseif phraseUnbindNum then Vanity.unbindSlot(phraseUnbindNum)
        elseif phraseSwapA then Vanity.swapSlots(phraseSwapA, phraseSwapB)
        elseif phraseSetNum then Vanity.setSlot(phraseSetNum, phraseSetKey)
        elseif applyComplex then Vanity.useComplexDescription()
        
        elseif morphMapForm3 and morphMapType3 and morphMapKey3 then
            Vanity.mapMorph(morphMapForm3, morphMapType3, morphMapKey3)
        elseif morphMapForm and morphMapKey then Vanity.mapMorph(morphMapForm, morphMapKey)
        elseif morphUnmapForm then Vanity.unmapMorph(morphUnmapForm, morphUnmapTarget ~= "" and morphUnmapTarget or nil)
        elseif morphList then Vanity.listMorphs()
        elseif morphManualForm then
            if morphManualForm == "clear" or morphManualForm == "none" then Vanity.handleUnmorph()
            else Vanity.handleMorph(morphManualForm) end
        elseif formManualForm then
            if formManualForm == "clear" or formManualForm == "none" then Vanity.handleUnmorph()
            else Vanity.handleMorph(formManualForm) end
        
        else
            Vanity.echo(string.format("%sUnknown command or invalid syntax. Type %svanity help%s for options.<reset>", Vanity.config.colors.error, Vanity.config.colors.highlight, Vanity.config.colors.error))
        end
    end
end

-- =========================================================================
-- Initialization
-- =========================================================================
function Vanity.init()
    if Vanity.aliasHandler then killAlias(Vanity.aliasHandler) end
    if Vanity.poseAliasHandler then killAlias(Vanity.poseAliasHandler) end
    if Vanity.unposeAliasHandler then killAlias(Vanity.unposeAliasHandler) end
    if Vanity.vocalAliasHandler then killAlias(Vanity.vocalAliasHandler) end
    if Vanity.roomHandler then killAnonymousEventHandler(Vanity.roomHandler) end
    if Vanity.morphAliasHandler then killAlias(Vanity.morphAliasHandler) end
    if Vanity.unmorphAliasHandler then killAlias(Vanity.unmorphAliasHandler) end
    if Vanity.morphTrig then killTrigger(Vanity.morphTrig) end
    if Vanity.coronaTrig then killTrigger(Vanity.coronaTrig) end
    if Vanity.coronaNextTrig then killTrigger(Vanity.coronaNextTrig) end
    if Vanity.unmorphTrig then killTrigger(Vanity.unmorphTrig) end
    if Vanity.unmorphFailTrig then killTrigger(Vanity.unmorphFailTrig) end
    if Vanity.skillHandler then killAnonymousEventHandler(Vanity.skillHandler) end
    if Vanity.statusHandler then killAnonymousEventHandler(Vanity.statusHandler) end
    
    Vanity.aliasHandler = tempAlias("^vanity(?: (.*))?$", [[
        local args = matches[2] or ""
        Vanity.handleCommand(args)
    ]])
    
    Vanity.poseAliasHandler = tempAlias("^(?i)(t?pose)\\s+(.+)$", [[
        if not Vanity.hasPoses or Vanity.disablePoses then
            Vanity.echo(string.format("%sPoses are unavailable until level 50.<reset>", Vanity.config.colors.error))
            return
        end
        local cmdType = matches[2]:upper()
        local text = matches[3]
        send(matches[1]) 
        Vanity.currentPose = { type = cmdType, text = text }
        Vanity.save()
    ]])
    
    Vanity.unposeAliasHandler = tempAlias("^(?i)unpose$", [[
        if not Vanity.hasPoses or Vanity.disablePoses then
            return
        end
        send(matches[1])
        Vanity.currentPose = { type = "None", text = "Not set" }
        Vanity.save()
    ]])
    
    Vanity.morphAliasHandler = tempAlias("^(?i)morph\\s+(.+)$", [[
        local form = matches[2]:match("^%s*(.-)%s*$"):lower()
        Vanity.pendingMorph = form
        send(matches[1])
        Vanity.hasMetamorphosis = true
        tempTimer(2.5, function()
            if Vanity.pendingMorph == form then
                Vanity.pendingMorph = nil
            end
        end)
    ]])
    
    Vanity.unmorphAliasHandler = tempAlias("^(?i)unmorph$", [[
        send(matches[1])
    ]])
    
    Vanity.vocalAliasHandler = tempAlias("^(?i)set\\s+(voice|accent)\\s+(.+)$", [[
        local vType = matches[2]:lower()
        local text = matches[3]
        send(matches[1]) 
        
        if text:lower() == "none" or text:lower() == "clear" then
            text = "None"
        end
        
        if vType == "voice" then
            Vanity.currentVoice = text
            Vanity.currentAccent = "None"
        else
            Vanity.currentAccent = text
            Vanity.currentVoice = "None"
        end
        Vanity.save()
    ]])

    if Vanity.vocalTrig1 then killTrigger(Vanity.vocalTrig1) end
    Vanity.vocalTrig1 = tempRegexTrigger("(?i)You will now speak with an? (.*) (voice|accent)\\.$", [[
        local text = matches[2]
        local vType = matches[3]:lower()
        if vType == "voice" then
            Vanity.currentVoice = text
            Vanity.currentAccent = "None"
        else
            Vanity.currentAccent = text
            Vanity.currentVoice = "None"
        end
        Vanity.save()
        if Vanity.config.debug then Vanity.echo("Server " .. vType .. " change intercepted.") end
    ]])

    if Vanity.vocalTrig2 then killTrigger(Vanity.vocalTrig2) end
    Vanity.vocalTrig2 = tempRegexTrigger("(?i)Your (voice|accent) is now (?:set to )?(.*)\\.$", [[
        local vType = matches[2]:lower()
        local text = matches[3]
        text = text:gsub("%.$", "")
        
        if text:lower() == "none" or text:lower() == "clear" then
            text = "None"
        end
        
        if vType == "voice" then
            Vanity.currentVoice = text
            Vanity.currentAccent = "None"
        else
            Vanity.currentAccent = text
            Vanity.currentVoice = "None"
        end
        Vanity.save()
        if Vanity.config.debug then Vanity.echo("Server " .. vType .. " change intercepted.") end
    ]])
    
    Vanity.coronaTrig = tempRegexTrigger("(?i)^You are surrounded by a shining corona of blinding light as your soul is transformed by metamorphosis\\.?$", [[
        Vanity.hasMetamorphosis = true
        if Vanity.coronaNextTrig then killTrigger(Vanity.coronaNextTrig) end
        
        local timerId
        Vanity.coronaNextTrig = tempRegexTrigger("^.+$", function()
            local rawLine = line:lower()
            local detectedForm = nil
            
            local searchForms = {}
            for _, f in ipairs(Vanity.knownForms) do
                table.insert(searchForms, f)
            end
            for f, _ in pairs(Vanity.morphs) do
                if not table.contains(searchForms, f) then
                    table.insert(searchForms, f)
                end
            end
            table.sort(searchForms, function(a, b) return #a > #b end)
            
            for _, f in ipairs(searchForms) do
                if rawLine:find("%f[%a]" .. f .. "%f[%A]") then
                    detectedForm = f
                    break
                end
            end
            
            if detectedForm then
                if Vanity.coronaNextTrig then killTrigger(Vanity.coronaNextTrig); Vanity.coronaNextTrig = nil end
                if timerId then killTimer(timerId); timerId = nil end
                Vanity.pendingMorph = nil
                Vanity.handleMorph(detectedForm)
            end
        end)
        
        timerId = tempTimer(1.5, function()
            if Vanity.coronaNextTrig then
                killTrigger(Vanity.coronaNextTrig)
                Vanity.coronaNextTrig = nil
            end
            if Vanity.pendingMorph then
                local fallbackForm = Vanity.pendingMorph
                Vanity.pendingMorph = nil
                Vanity.handleMorph(fallbackForm)
            end
        end)
    ]])

    Vanity.unmorphTrig = tempRegexTrigger("(?i)^Your soul quakes and shifts as the spirits depart, leaving you .+ once more\\.$", [[
        Vanity.handleUnmorph()
    ]])

    Vanity.unmorphFailTrig = tempRegexTrigger("(?i)^You are (?:already in your natural form|not currently morphed)\\.$", [[
        Vanity.currentForm = "None"
        Vanity.save()
    ]])
    
    Vanity.roomHandler = registerAnonymousEventHandler("gmcp.Room.Info", "Vanity.onRoomMove")
    Vanity.skillHandler = registerAnonymousEventHandler("gmcp.Char.Skills.Groups", "Vanity.onSkillGroups")
    Vanity.statusHandler = registerAnonymousEventHandler("gmcp.Char.Status", "Vanity.onStatus")

    Vanity.load()
    
    if gmcp and gmcp.Char then
        if gmcp.Char.Status then
            Vanity.onStatus()
        end
        if gmcp.Char.Skills and gmcp.Char.Skills.Groups then
            Vanity.onSkillGroups()
        end
    end
    
    Vanity.echo("Manager Initialized. Type " .. Vanity.config.colors.highlight .. "vanity<reset> to view your dashboard.")
end

Vanity.init()