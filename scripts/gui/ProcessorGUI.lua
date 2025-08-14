---@class ProcessorGUI
---@field enableHud boolean
ProcessorGUI = {}

ProcessorGUI.PROFILES_FILENAME = g_currentModDirectory .. 'xml/guiProfiles.xml'
ProcessorGUI.TEXTURE_CONFIG_FILENAME = g_currentModDirectory .. 'textures/ui_elements.xml'
ProcessorGUI.USER_SETTINGS_FILENAME = g_currentModSettingsDirectory .. 'userSettings.xml'
ProcessorGUI.MOD_SETTINGS_FOLDER = g_currentModSettingsDirectory

ProcessorGUI.L10N_TEXTS = {
    TITLE_INPUT = g_i18n:getText('ui_dialogTitleInput'),
    TITLE_OUTPUT = g_i18n:getText('ui_dialogTitleOutput'),
    INPUT = g_i18n:getText('ui_input'),
    INPUTS = g_i18n:getText('ui_inputs'),
    OUTPUT = g_i18n:getText('ui_output'),
    OUTPUTS = g_i18n:getText('ui_outputs'),
    ENABLE_HUD = g_i18n:getText('action_enableHud'),
    DISABLE_HUD = g_i18n:getText('action_disableHud'),
}

local ProcessorGUI_mt = Class(ProcessorGUI)

function ProcessorGUI.new()
    ---@type ProcessorGUI
    local self = setmetatable({}, ProcessorGUI_mt)

    self.enableHud = true

    -- TEMPORARILY DISABLED: Console commands causing memory issues
    -- if g_debugMaterialProcessor then
    --     addConsoleCommand('procReloadGui', '', 'consoleReloadGui', self)
    --     addConsoleCommand('procToggleOption', '', 'consoleToggleOption', self)
    --     addConsoleCommand('procTestDialog', '', 'consoleTestDialog', self)
    --     addConsoleCommand('procTestVehicle', '', 'consoleTestVehicle', self)
    --     addConsoleCommand('procDebugInfo', '', 'consoleDebugInfo', self)
    --     addConsoleCommand('procScanAll', '', 'consoleScanAll', self)
    -- end

    return self
end

function ProcessorGUI:consoleReloadGui()
    self:reload()

    return 'GUI reloaded'
end

function ProcessorGUI:consoleScanAll()
    print("=== Full Vehicle Scan ===")
    
    -- Check different vehicle tables
    print("Mission state:")
    print("  g_currentMission:", g_currentMission and "EXISTS" or "nil")
    print("  g_currentMission.vehicles:", g_currentMission and g_currentMission.vehicles and "EXISTS" or "nil")
    print("  g_currentMission.vehicleSystem:", g_currentMission and g_currentMission.vehicleSystem and "EXISTS" or "nil")
    
    if g_currentMission and g_currentMission.vehicles then
        local count = 0
        for _ in pairs(g_currentMission.vehicles) do
            count = count + 1
        end
        print(string.format("  g_currentMission.vehicles count: %d", count))
    end
    
    -- Try different ways to find vehicles
    local vehicleTables = {}
    
    if g_currentMission then
        if g_currentMission.vehicles then
            table.insert(vehicleTables, {name = "g_currentMission.vehicles", table = g_currentMission.vehicles})
        end
        if g_currentMission.vehicleSystem and g_currentMission.vehicleSystem.vehicles then
            table.insert(vehicleTables, {name = "g_currentMission.vehicleSystem.vehicles", table = g_currentMission.vehicleSystem.vehicles})
        end
        if g_currentMission.accessHandler and g_currentMission.accessHandler.vehicles then
            table.insert(vehicleTables, {name = "g_currentMission.accessHandler.vehicles", table = g_currentMission.accessHandler.vehicles})
        end
    end
    
    if g_vehicleManager and g_vehicleManager.vehicles then
        table.insert(vehicleTables, {name = "g_vehicleManager.vehicles", table = g_vehicleManager.vehicles})
    end
    
    print(string.format("\nFound %d vehicle tables to check", #vehicleTables))
    
    local totalVehicles = 0
    local materialProcessorCount = 0
    
    for tableIdx, vehicleTable in ipairs(vehicleTables) do
        print(string.format("\n=== Checking %s ===", vehicleTable.name))
        
        local vehicleCount = 0
        for _, vehicle in pairs(vehicleTable.table) do
            vehicleCount = vehicleCount + 1
            totalVehicles = totalVehicles + 1
            
            print(string.format("Vehicle %d: %s", vehicleCount, vehicle and vehicle.getFullName and vehicle:getFullName() or "UNKNOWN"))
            
            if vehicle then
                -- Show all specializations
                local hasProcessor = false
                local processorSpec = nil
                
                for specName, specData in pairs(vehicle) do
                    if type(specName) == "string" and specName:find("spec_") == 1 then
                        if type(specData) == "table" and specData.processor then
                            print(string.format("  ✓ %s: HAS PROCESSOR! (%d configs)", specName, #specData.processor.configurations or 0))
                            hasProcessor = true
                            processorSpec = specData
                            
                            -- Show configurations
                            if specData.processor.configurations then
                                for i, config in ipairs(specData.processor.configurations) do
                                    print(string.format("    Config %d: %s", i, config.name or "unnamed"))
                                end
                            end
                        end
                    end
                end
                
                if hasProcessor then
                    materialProcessorCount = materialProcessorCount + 1
                    print(string.format("  >>> MATERIAL PROCESSOR VEHICLE FOUND! <<<"))
                    
                    -- Try to manually trigger dialog
                    if processorSpec and g_processorConfigurationDialog then
                        print("  Attempting to open dialog...")
                        g_processorConfigurationDialog:show(processorSpec.processor)
                        print("  Dialog command sent!")
                        return "Found MaterialProcessor vehicle and opened dialog!"
                    else
                        print("  Dialog system not available")
                    end
                end
            end
        end
        
        print(string.format("Vehicles in %s: %d", vehicleTable.name, vehicleCount))
    end
    
    print(string.format("\n=== SCAN COMPLETE ==="))
    print(string.format("Total vehicles across all tables: %d", totalVehicles))
    print(string.format("MaterialProcessor vehicles: %d", materialProcessorCount))
    
    if totalVehicles == 0 then
        print("\nNo vehicles found at all! This could mean:")
        print("1. You're not in a game/mission")
        print("2. No vehicles have been spawned/bought yet")
        print("3. The vehicle tables have changed in FS25")
        return "No vehicles found - try spawning/buying a vehicle first"
    end
    
    return string.format("Found %d MaterialProcessor vehicles out of %d total", materialProcessorCount, totalVehicles)
end

function ProcessorGUI:consoleDebugInfo()
    print("=== MaterialProcessor Debug Info ===")
    print("g_currentModName:", g_currentModName)
    print("MaterialProcessor.SPEC_NAME:", MaterialProcessor.SPEC_NAME)
    print("g_materialProcessorMod:", g_materialProcessorMod and "EXISTS" or "nil")
    if g_materialProcessorMod then
        print("g_materialProcessorMod.gui:", g_materialProcessorMod.gui and "EXISTS" or "nil")
    end
    print("g_processorGui:", g_processorGui and "EXISTS" or "nil")
    
    -- Check if specialization is registered
    print("\n=== Specialization Registration ===")
    local specTable = g_specializationManager:getSpecializationByName("materialProcessor")
    print("Specialization 'materialProcessor':", specTable and "REGISTERED" or "NOT FOUND")
    if specTable then
        print("  className:", specTable.className)
        print("  filename:", specTable.filename)
    end
    
    return "Debug info printed"
end

function ProcessorGUI:consoleTestVehicle()
    print("=== MaterialProcessor Vehicle Test ===")
    
    -- Check controlled vehicle
    local controlledVehicle = g_currentMission.controlledVehicle
    print(string.format("Controlled vehicle: %s", controlledVehicle and controlledVehicle:getFullName() or "NONE"))
    
    -- Check player vehicle
    local playerVehicle = g_currentMission.player and g_currentMission.player.rootVehicle
    print(string.format("Player root vehicle: %s", playerVehicle and playerVehicle:getFullName() or "NONE"))
    
    -- Check entered vehicle
    local enteredVehicle = g_currentMission.player and g_currentMission.player.isEntered and g_currentMission.player.isControlled and g_currentMission.player.rootVehicle
    print(string.format("Entered vehicle: %s", enteredVehicle and enteredVehicle:getFullName() or "NONE"))
    
    -- Try all possible vehicles
    local vehicles = {controlledVehicle, playerVehicle, enteredVehicle}
    
    for i, vehicle in ipairs(vehicles) do
        if vehicle then
            print(string.format("\n=== Checking Vehicle %d: %s ===", i, vehicle:getFullName()))
            
            -- List all specializations to see what's available
            print("All specializations:")
            for specName, specData in pairs(vehicle) do
                if type(specName) == "string" and specName:find("spec_") == 1 then
                    print(string.format("  %s = %s", specName, type(specData)))
                end
            end
            
            -- Check different ways to access MaterialProcessor
            print("\nMaterialProcessor checks:")
            local mpSpec1 = vehicle[MaterialProcessor.SPEC_NAME] -- spec_FS25_MaterialProcessor.materialProcessor
            local mpSpec2 = vehicle["spec_materialProcessor"]
            local mpSpec3 = vehicle.spec_materialProcessor
            local mpSpec4 = vehicle["spec_FS25_MaterialProcessor.materialProcessor"]
            
            print(string.format("  MaterialProcessor.SPEC_NAME (%s): %s", MaterialProcessor.SPEC_NAME, mpSpec1 and "FOUND" or "nil"))
            print(string.format("  vehicle['spec_materialProcessor']: %s", mpSpec2 and "FOUND" or "nil"))
            print(string.format("  vehicle.spec_materialProcessor: %s", mpSpec3 and "FOUND" or "nil"))
            print(string.format("  vehicle['spec_FS25_MaterialProcessor.materialProcessor']: %s", mpSpec4 and "FOUND" or "nil"))
            
            -- Check if any of these have processor data
            local specs = {mpSpec1, mpSpec2, mpSpec3, mpSpec4}
            for j, spec in ipairs(specs) do
                if spec and spec.processor then
                    print(string.format("  ✓ Spec %d has processor with %d configurations", j, #spec.processor.configurations))
                    
                    -- List configurations
                    for k, config in ipairs(spec.processor.configurations) do
                        print(string.format("    Config %d: %s", k, config.name))
                    end
                    
                    -- Check action events
                    if spec.actionEvents then
                        print(string.format("  ✓ Spec %d has %d action events", j, #spec.actionEvents))
                        for k, event in ipairs(spec.actionEvents) do
                            print(string.format("    Event %d: actionEventId=%s", k, tostring(event.actionEventId)))
                        end
                    else
                        print(string.format("  ✗ Spec %d has no action events", j))
                    end
                    
                    -- Try manual dialog
                    print(string.format("  Testing manual dialog for spec %d...", j))
                    if g_processorConfigurationDialog then
                        g_processorConfigurationDialog:show(spec.processor)
                        print("  ✓ Manual dialog triggered")
                    else
                        print("  ✗ Dialog system not available")
                    end
                    
                    return string.format("Found working MaterialProcessor in vehicle %d", i)
                elseif spec then
                    print(string.format("  ✗ Spec %d exists but no processor", j))
                end
            end
        end
    end
    
    -- Scan all vehicles in mission with the correct spec name
    print("\n=== Scanning all mission vehicles ===")
    local count = 0
    if g_currentMission.vehicles then
        for _, vehicle in pairs(g_currentMission.vehicles) do
            local spec = vehicle[MaterialProcessor.SPEC_NAME] or vehicle["spec_materialProcessor"] or vehicle["spec_FS25_MaterialProcessor.materialProcessor"]
            if spec then
                count = count + 1
                print(string.format("Found MaterialProcessor vehicle: %s", vehicle:getFullName()))
                
                if spec.processor then
                    print(string.format("  Has processor with %d configurations", #spec.processor.configurations))
                    for k, config in ipairs(spec.processor.configurations) do
                        print(string.format("    Config %d: %s", k, config.name))
                    end
                end
            end
        end
    end
    
    print(string.format("\nTotal MaterialProcessor vehicles found: %d", count))
    return string.format("Scan complete - found %d MaterialProcessor vehicles", count)
end

function ProcessorGUI:consoleTestDialog()
    if g_processorConfigurationDialog then
        print("Testing MaterialProcessor dialog - opening with dummy data")
        -- For testing purposes, try to show the dialog even without a processor
        g_processorConfigurationDialog:show(nil)
        return 'Test dialog opened'
    else
        return 'Dialog not loaded'
    end
end

function ProcessorGUI:consoleToggleOption(name)
    local processor

    if g_processorConfigurationDialog.isOpen then
        processor = g_processorConfigurationDialog.processor
    end

    if processor == nil then
        return 'Active processor not found'
    end

    if name == 'canDischargeToAnyObject' then
        processor.canDischargeToAnyObject = not processor.canDischargeToAnyObject
        return 'canDischargeToAnyObject: ' .. tostring(processor.canDischargeToAnyObject)
    elseif name == 'canDischargeToGroundAnywhere' then
        processor.canDischargeToGroundAnywhere = not processor.canDischargeToGroundAnywhere
        return 'canDischargeToGroundAnywhere: ' .. tostring(processor.canDischargeToGroundAnywhere)
    end

    return 'Unknown option, available options: canDischargeToAnyObject, canDischargeToGroundAnywhere'
end

---@param enabled boolean
function ProcessorGUI:setEnableHUD(enabled)
    if self.enableHud ~= enabled then
        self.enableHud = enabled

        self:saveUserSettings()
    end
end

function ProcessorGUI:load()
    g_gui.currentlyReloading = true

    -- Clear and reload texture config like TerraFarm does
    g_overlayManager.textureConfigs['materialProcessor'] = nil
    g_overlayManager:addTextureConfigFile(ProcessorGUI.TEXTURE_CONFIG_FILENAME, 'materialProcessor')

    self:loadProfiles()
    self:loadDialogs()
    self:loadUserSettings()

    g_gui.currentlyReloading = false
end

function ProcessorGUI:delete()
    if g_processorConfigurationDialog.isOpen then
        g_processorConfigurationDialog:close()
    end

    g_processorConfigurationDialog:delete()
end

function ProcessorGUI:reload()
    Logging.info('Reloading GUI ..')

    local selectedProcessor

    if g_processorConfigurationDialog.isOpen then
        selectedProcessor = g_processorConfigurationDialog.processor
    end

    self:delete()
    self:load()

    g_processorHud:reload()

    if selectedProcessor then
        g_processorConfigurationDialog:show(selectedProcessor)
    end
end

function ProcessorGUI:loadProfiles()
    if not g_gui:loadProfiles(ProcessorGUI.PROFILES_FILENAME) then
        Logging.error('Failed to load profiles: %s', ProcessorGUI.PROFILES_FILENAME)
    end
end

function ProcessorGUI:loadDialogs()
    print("Loading MaterialProcessor dialogs...")
    ---@diagnostic disable-next-line: lowercase-global
    g_processorConfigurationDialog = ProcessorConfigurationDialog.new()
    g_processorConfigurationDialog:load()
    print("MaterialProcessor dialog loaded successfully")
end

function ProcessorGUI:openConfigurationDialog(processor)
    if g_processorConfigurationDialog then
        print("Opening MaterialProcessor dialog for processor")
        g_processorConfigurationDialog:show(processor)
    else
        print("Dialog not loaded - trying to load it now")
        self:loadDialogs()
        if g_processorConfigurationDialog then
            g_processorConfigurationDialog:show(processor)
        end
    end
end

function ProcessorGUI:loadUserSettings()
    ---@type XMLFile | nil
    local xmlFile = XMLFile.loadIfExists('materialProcessorUserSettings', ProcessorGUI.USER_SETTINGS_FILENAME)

    if xmlFile ~= nil then
        self.enableHud = xmlFile:getBool('userSettings.enableHud', self.enableHud)

        xmlFile:delete()
    end
end

function ProcessorGUI:saveUserSettings()
    createFolder(ProcessorGUI.MOD_SETTINGS_FOLDER)

    ---@type XMLFile | nil
    local xmlFile = XMLFile.create('materialProcessorUserSettings', ProcessorGUI.USER_SETTINGS_FILENAME, 'userSettings')

    if xmlFile ~= nil then
        xmlFile:setBool('userSettings.enableHud', self.enableHud)
        xmlFile:save()
        xmlFile:delete()
    end
end
