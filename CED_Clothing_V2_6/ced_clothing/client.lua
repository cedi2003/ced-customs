local names={'Gesicht','Maske','Haare','Arme / Oberkörper','Hose','Tasche','Schuhe','Accessoires','Untershirt','Schutzweste','Aufdruck','Oberteil'}
local props={[0]='Hut',[1]='Brille',[2]='Ohren',[6]='Uhr',[7]='Armband'}
function ready() return true end
local function freemode(p)
 return GetEntityModel(p)==joaat('mp_m_freemode_01') or GetEntityModel(p)==joaat('mp_f_freemode_01')
end
local packs={mpmyakipackthvc='Black Ghost',mpfyakipackthvc='Black Ghost',mpmblackhardline='Black Hardline',mpfblackhardline='Black Hardline',mpmfreemode01mpmyakipackthvc='Black Ghost',mpffreemode01mpfyakipackthvc='Black Ghost',mpmfreemode01mpmblackhardline='Black Hardline',mpffreemode01mpfblackhardline='Black Hardline'}
local function packLabel(name)
 return packs[(name or ''):lower():gsub('[^%w]','')]
end
local previousBody=nil
local notice=nil
local function rememberBody(p)
 previousBody={model=GetEntityModel(p),parts={}}
 for _,i in ipairs({3,8,11}) do previousBody.parts[#previousBody.parts+1]={i,GetPedDrawableVariation(p,i),GetPedTextureVariation(p,i)} end
end
local function customRows(p,rows)
 for k=0,GetPedCollectionsCount(p)-1 do
  local collection=GetPedCollectionName(p,k)
  local label=packLabel(collection)
  if label then
   for i=0,11 do
    local count=GetNumberOfPedCollectionDrawableVariations(p,i,collection)
    if count>0 then
     local current=GetPedDrawableVariation(p,i)
     local selected=GetPedCollectionNameFromDrawable(p,i,current)==collection
     local v=selected and GetPedCollectionLocalIndexFromDrawable(p,i,current) or 0
     rows[#rows+1]={id='custom:'..collection..':'..i,label=label..' · '..names[i+1],v=v,max=count-1,t=selected and GetPedTextureVariation(p,i) or 0,tm=GetNumberOfPedCollectionTextureVariations(p,i,collection,v)-1,custom=true,selected=selected,global=GetPedDrawableGlobalIndexFromCollection(p,i,collection,v)}
    end
   end
  end
 end
end
function refresh()
 local p=PlayerPedId() local rows={}
 for i=0,11 do
  local v=GetPedDrawableVariation(p,i)
  local row={id='c'..i,label=names[i+1],v=v,max=GetNumberOfPedDrawableVariations(p,i)-1,t=GetPedTextureVariation(p,i),tm=GetNumberOfPedTextureVariations(p,i,v)-1}
  if freemode(p) and i~=3 and i~=8 then
   row.allowed={}
   for j=0,row.max do if not packLabel(GetPedCollectionNameFromDrawable(p,i,j)) then row.allowed[#row.allowed+1]=j end end
  end
  rows[#rows+1]=row
 end
 for i,n in pairs(props) do local v=GetPedPropIndex(p,i) rows[#rows+1]={id='p'..i,label=n,v=v,min=-1,max=GetNumberOfPedPropDrawableVariations(p,i)-1,t=math.max(0,GetPedPropTextureIndex(p,i)),tm=v>=0 and GetNumberOfPedPropTextureVariations(p,i,v)-1 or 0} end
 if freemode(p) then customRows(p,rows) end
 SendNUIMessage({open=true,notice=notice,rows=rows,freemode=freemode(p),actions={{id='male',label='Männlich'},{id='female',label='Weiblich'},{id='save',label='Outfit speichern'},{id='load',label='Outfit laden'},{id='delete',label='Outfit löschen'},{id='rotate',label='Drehen'},{id='bodyfix',label='Arme / Untershirt zurücksetzen'},{id='bodyundo',label='Vorheriges Oberteil wiederherstellen'}}})
end
RegisterNUICallback('change',function(d,cb)
 local p=PlayerPedId()
 notice=nil
 if not freemode(p) then refresh() cb(false) return end
 local collection,component=d.id:match('^custom:(.+):(%d+)$')
 if collection then
  local i=tonumber(component) local v=math.floor(tonumber(d.v) or 0) local t=math.floor(tonumber(d.t) or 0)
  if packLabel(collection) and i>=0 and i<=11 and v>=0 and v<GetNumberOfPedCollectionDrawableVariations(p,i,collection) then
   local count=GetNumberOfPedCollectionTextureVariations(p,i,collection,v)
   if count>0 then
    if i==11 then rememberBody(p) end
    t=math.max(0,math.min(t,count-1))
    local global=GetPedDrawableGlobalIndexFromCollection(p,i,collection,v)
    if global>=0 and global<GetNumberOfPedDrawableVariations(p,i) then
     SetPedComponentVariation(p,i,global,t,0)
     Wait(100)
     if GetPedDrawableVariation(p,i)~=global or GetPedTextureVariation(p,i)~=t then
      SetPedCollectionComponentVariation(p,i,collection,v,t,0)
      Wait(100)
     end
     notice=GetPedDrawableVariation(p,i)==global and GetPedTextureVariation(p,i)==t and ('GTA-ID '..global..' aktiv. Falls unsichtbar: Modell oder Textur prüfen.') or ('Anziehen fehlgeschlagen: GTA-ID '..global)
    else notice='Ungültige globale Kleidungs-ID.' end
   else notice='Keine gültige Textur gefunden.' end
  end
  refresh() cb(true) return
 end
 local i=tonumber(d.id:sub(2)) local v=math.floor(tonumber(d.v) or 0) local t=math.floor(tonumber(d.t) or 0)
 if d.id:sub(1,1)=='c' and i>=0 and i<=11 and v>=0 and v<GetNumberOfPedDrawableVariations(p,i) then SetPedComponentVariation(p,i,v,math.max(0,math.min(t,GetNumberOfPedTextureVariations(p,i,v)-1)),0)
 elseif props[i] then if v==-1 then ClearPedProp(p,i) elseif v>=0 and v<GetNumberOfPedPropDrawableVariations(p,i) then SetPedPropIndex(p,i,v,math.max(0,math.min(t,GetNumberOfPedPropTextureVariations(p,i,v)-1)),true) end end
 refresh() cb(true)
end)
RegisterNUICallback('action',function(d,cb)
 local p=PlayerPedId()
 if d.id=='male' or d.id=='female' then local h=joaat(d.id=='male' and 'mp_m_freemode_01' or 'mp_f_freemode_01') RequestModel(h) local untilTime=GetGameTimer()+5000 while not HasModelLoaded(h) and GetGameTimer()<untilTime do Wait(20) end if HasModelLoaded(h) then SetPlayerModel(PlayerId(),h) SetPedDefaultComponentVariation(PlayerPedId()) SetModelAsNoLongerNeeded(h) Wait(350) end
 elseif d.id=='bodyfix' then
  notice=nil
  -- Base-game fallback; not a guaranteed match for every custom jacket.
  for _,i in ipairs({3,8}) do if freemode(p) and GetNumberOfPedDrawableVariations(p,i)>0 then SetPedComponentVariation(p,i,0,0,0) end end
 elseif d.id=='bodyundo' then
  if previousBody and previousBody.model==GetEntityModel(p) then for _,x in ipairs(previousBody.parts) do SetPedComponentVariation(p,x[1],x[2],x[3],0) end end
 elseif d.id=='rotate'  then SetEntityHeading(p,GetEntityHeading(p)+45)
 elseif d.id=='save' then local a={model=GetEntityModel(p),c={},p={}} for i=0,11 do a.c[#a.c+1]={i,GetPedDrawableVariation(p,i),GetPedTextureVariation(p,i),GetPedCollectionNameFromDrawable(p,i,GetPedDrawableVariation(p,i)),GetPedCollectionLocalIndexFromDrawable(p,i,GetPedDrawableVariation(p,i))} end for i in pairs(props) do a.p[#a.p+1]={i,GetPedPropIndex(p,i),GetPedPropTextureIndex(p,i)} end SetResourceKvp('outfit',json.encode(a))
 elseif d.id=='delete' then DeleteResourceKvp('outfit')
 elseif d.id=='load' then local s=GetResourceKvpString('outfit') if s then local a=json.decode(s) if a.model==GetEntityModel(p) then for _,x in ipairs(a.c) do if x[4] and x[5] and x[5]>=0 and x[5]<GetNumberOfPedCollectionDrawableVariations(p,x[1],x[4]) then SetPedCollectionComponentVariation(p,x[1],x[4],x[5],x[3],0) elseif x[2]>=0 and x[2]<GetNumberOfPedDrawableVariations(p,x[1]) then SetPedComponentVariation(p,x[1],x[2],x[3],0) end end for _,x in ipairs(a.p) do if x[2]<0 then ClearPedProp(p,x[1]) else SetPedPropIndex(p,x[1],x[2],x[3],true) end end end end end
 refresh() cb(true)
end)
local cam=nil
local angle, elevation, distance=0, 12, 2.8
local function stopCamera()
 if cam then RenderScriptCams(false,false,0,true,true) DestroyCam(cam,false) cam=nil end
end
local function updateCamera()
 local entity=PlayerPedId()
 if not cam or entity==0 or not DoesEntityExist(entity) then return end
 local pos=GetEntityCoords(entity)
 local a,e=math.rad(angle),math.rad(elevation)
 local z=pos.z+0.35
 SetCamCoord(cam,pos.x+math.sin(a)*math.cos(e)*distance,pos.y+math.cos(a)*math.cos(e)*distance,z+math.sin(e)*distance)
 PointCamAtCoord(cam,pos.x,pos.y,z)
end
local function startCamera()
 local entity=PlayerPedId()
 angle=-GetEntityHeading(entity) elevation=12 distance=2.8
 cam=CreateCam('DEFAULT_SCRIPTED_CAMERA',true)
 SetCamFov(cam,45.0) updateCamera() RenderScriptCams(true,false,0,true,true)
end
RegisterNUICallback('camera',function(d,cb)
 if cam then
 angle=(angle+(tonumber(d.x) or 0))%360
 elevation=math.max(-15,math.min(65,elevation+(tonumber(d.y) or 0)))
 distance=math.max(0.9,math.min(5,distance+(tonumber(d.zoom) or 0)))
 updateCamera()
 end cb(true)
end)

local opened=false
local function close() opened=false stopCamera() SetNuiFocus(false,false) SendNUIMessage({open=false}) end
RegisterNUICallback('close',function(d,cb) close() cb(true) end)
RegisterCommand('kleidung',function() if opened then close() return end if not ready() then return end opened=true startCamera() SetNuiFocus(true,true) refresh() end,false)
RegisterKeyMapping('kleidung','CED kleidung','keyboard','F3')
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() then stopCamera() SetNuiFocus(false,false) end end)

CreateThread(function() while true do if opened then if not ready() or IsEntityDead(PlayerPedId()) then close() else updateCamera() end Wait(0) else Wait(250) end end end)
