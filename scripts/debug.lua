-- MaterialProcessor Debug Logging
print("=== MaterialProcessor Debug Mode Enabled ===")

-- Override ProcessorDischargeNode functions for debugging
local originalDischargeNodeUpdate = nil

function debugDischargeNode()
    if originalDischargeNodeUpdate == nil and ProcessorDischargeNode ~= nil then
        originalDischargeNodeUpdate = ProcessorDischargeNode.update
        
        -- Override the update function to add debug logging
        ProcessorDischargeNode.update = function(self, dt)
            -- Call original function first
            if originalDischargeNodeUpdate then
                originalDischargeNodeUpdate(self, dt)
            end
            
            -- Add debug logging for discharge attempts
            if self.isDischarging then
                local fillType = g_fillTypeManager:getFillTypeByIndex(self.vehicle:getFillUnitFillType(self.fillUnitIndex))
                local fillLevel = self.vehicle:getFillUnitFillLevel(self.fillUnitIndex)
                print(string.format("DEBUG: Discharging %s - Fill Level: %.2f", 
                    fillType and fillType.title or "UNKNOWN", fillLevel))
            end
        end
        
        print("DEBUG: ProcessorDischargeNode update function overridden for debugging")
    end
end

-- Hook into game update to apply our debug override
local originalVehicleUpdate = Vehicle.update
Vehicle.update = function(self, dt)
    originalVehicleUpdate(self, dt)
    
    -- Apply debug override once MaterialProcessor vehicles are loaded
    if self.spec_materialProcessor then
        debugDischargeNode()
    end
end

print("=== MaterialProcessor Debug Hooks Installed ===")