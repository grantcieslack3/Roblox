local GroundData=require(script.Parent.GroundData)

local TerrainBuilder={}
local RESOLUTION=4
local BASE=-16
local TOP=60
local VERSION=3
local alphabet="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local heights={}
for i=1,#alphabet do heights[alphabet:byte(i)]=i-13 end

local function layer(style,x,z,y,top)
    if y>=top then return Enum.Material.Air end
    local exposed=top-y<=6
    if not exposed then return Enum.Material.Ground end
    local patch=math.noise(x*.055,z*.047,17)
    if style=="water" then
        if top<1 then return Enum.Material.Mud end
        if patch>.18 then return Enum.Material.LeafyGrass end
    elseif style=="rail" then
        if patch<-.24 then return Enum.Material.Rock end
    elseif style=="desert" then
        if patch>.12 then return Enum.Material.Sand end
        if patch<-.26 then return Enum.Material.Sandstone end
    elseif patch>.16 then
        return Enum.Material.Grass
    end
    return Enum.Material.Ground
end

function TerrainBuilder.Build(terrain)
    if terrain:GetAttribute("JunkyardDirtTerrain")==VERSION then return false end
    terrain:SetMaterialColor(Enum.Material.Ground,Color3.fromRGB(135,103,72))
    terrain:SetMaterialColor(Enum.Material.Mud,Color3.fromRGB(99,85,65))
    terrain:SetMaterialColor(Enum.Material.Grass,Color3.fromRGB(107,113,67))
    terrain:SetMaterialColor(Enum.Material.LeafyGrass,Color3.fromRGB(101,112,80))
    terrain.WaterColor=Color3.fromRGB(92,127,112)
    terrain.WaterTransparency=.46
    terrain.WaterWaveSize=.12
    local depth=(TOP-BASE)/RESOLUTION
    for _,scene in ipairs(GroundData) do
        local rows=scene.rows
        local columns=#rows[1]
        for first=1,#rows,18 do
            local last=math.min(#rows,first+17)
            local materials,occupancy={},{}
            for i=first,last do
                local localX=i-first+1
                local mats,occ={},{}
                materials[localX],occupancy[localX]=mats,occ
                local wx=scene.x+(i-.5)*RESOLUTION
                local row=rows[i]
                for j=1,depth do
                    local level=BASE+(j-1)*RESOLUTION
                    local matRow,occRow={},{}
                    mats[j],occ[j]=matRow,occRow
                    for k=1,columns do
                        local wz=scene.z+(k-.5)*RESOLUTION
                        local top=heights[row:byte(k)]
                        local fill=math.clamp((top-level)/RESOLUTION,0,1)
                        local material=layer(scene.style,wx,wz,level,top)
                        if fill==0 and scene.style=="water" and level<0 and
                            ((wx-scene.ox)/174)^2+((wz-scene.oz)/130)^2<1 then
                            material=Enum.Material.Water
                            fill=1
                        end
                        matRow[k],occRow[k]=material,fill
                    end
                end
            end
            local region=Region3.new(
                Vector3.new(scene.x+(first-1)*RESOLUTION,BASE,scene.z),
                Vector3.new(scene.x+last*RESOLUTION,TOP,scene.z+columns*RESOLUTION)
            )
            terrain:WriteVoxels(region,RESOLUTION,materials,occupancy)
            task.wait()
        end
    end
    terrain:SetAttribute("JunkyardDirtTerrain",VERSION)
    return true
end

return TerrainBuilder

