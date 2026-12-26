-- HOWTO 15 Animation: BVH, step 6: walk and stand
-- Adding: an idle clip; W walks, no key stands (Fig.Keys test hook)
-- Needs topics 03, 06 and 14. Clips: LIB_MOCAP/library, as stick text: proc_walk is worked out by maths, iGame3D_underHandThrow is a BVH capture.

constant kWalk = "proc_walk"
constant kIdle = "iGame3D_underHandThrow"   -- it stands and shifts its weight before the throw
constant kM = 30   -- engine units a metre
local sClip, sFig, sT, sStepMS, sX, sClipNow, sTestKeys

on Game.OnStart
   Engine.ResetCamera
   Scene.ClearAll
   HUD.Clear
   Mesh.Define "Floor", MeshGrid(10, 4, 30)
   get Entity.Spawn("Floor", 0, 30, 150, "#204020")
   Clip.Read kWalk
   Clip.MakeMeshes kWalk, 300
   Clip.Read kIdle
   Clip.MakeMeshes kIdle, 90   -- standing still: its first 3 seconds, before the throw
   focus on nothing
   put Entity.Spawn(kWalk & ".1", -120, 30, 150, "white") into sFig
   SetObjectRotation sFig, 0, pi / 2, 0   -- turned to walk across (+X)
   put -120 into sX
   put Engine.Info("stepMS") into sStepMS   -- 33 in Vibecode3D; ask, never assume
   put 0 into sT
end Game.OnStart

on Game.OnUpdate
   local tKeys, tClip, tSpeed
   put Fig.Keys() into tKeys
   if 119 is among the items of tKeys or 87 is among the items of tKeys then   -- W: walk
      put kWalk into tClip
      put sClip[kWalk]["travel"] * kM * sStepMS / 1000 into tSpeed
   else   -- no key: stand and fidget
      put kIdle into tClip
      put 0 into tSpeed
   end if
   if tClip is not sClipNow then   -- a new clip starts from its first frame
      put tClip into sClipNow
      put 0 into sT
   end if
   add tSpeed to sX
   if sX > 120 then put -120 into sX
   SetObjectPosition sFig, sX, 30, 150
   add sClip[tClip]["fps"] * sStepMS / 1000 to sT
   Fig.Show tClip & "." & (trunc(sT) mod sClip[tClip]["meshes"]) + 1
end Game.OnUpdate

-- read a LIB_MOCAP stick clip: header lines ("fps,30") into sClip[pName][...], frames into sClip[pName]["frame"][n]
on Clip.Read pName
   local tFile, tLine, tN
   put Game.FindFile("LIB_MOCAP/library/" & pName & "/" & pName & "_stick.txt") into tFile
   if tFile is empty then
      HUD.Set "Err", "NO CLIP " & toUpper(pName), 20, 150, 12
      exit Clip.Read
   end if
   put 0 into tN
   repeat for each line tLine in URL ("file:" & tFile)
      if tLine is empty or char 1 of tLine is "#" then next repeat
      if char 1 of tLine is "-" or char 1 of tLine is a number then
         add 1 to tN
         put tLine into sClip[pName]["frame"][tN]   -- x,y,z of every joint, metres, y up
      else
         put item 2 to -1 of tLine into sClip[pName][item 1 of tLine]   -- e.g. fps, travel, cycle, edges
      end if
   end repeat
   put tN into sClip[pName]["frames"]
end Clip.Read

-- one frame as a wire mesh: a point a joint, a line an edge ("0-1" = joints 0 and 1)
function Clip.Mesh pName, pFrame
   local tM, tV, tE
   put Mesh.New() into tM
   put sClip[pName]["frame"][pFrame] into tV
   split tV by comma
   repeat with i = 0 to sClip[pName]["joints"] - 1
      Mesh.AddVertex tM, tV[3 * i + 1] * kM, -tV[3 * i + 2] * kM, tV[3 * i + 3] * kM   -- up is minus Y
   end repeat
   set the itemDel to "-"
   repeat for each word tE in sClip[pName]["edges"]
      Mesh.AddLine tM, item 1 of tE + 1, item 2 of tE + 1   -- the file counts joints from 0
   end repeat
   set the itemDel to comma
   return tM
end Clip.Mesh

-- one mesh a frame, made once: "<name>.1", "<name>.2" ... Only the clip's cycle when it has one
on Clip.MakeMeshes pName, pMax
   local tFrom, tTo, tK
   put 1 into tFrom
   put min(pMax, sClip[pName]["frames"]) into tTo
   if sClip[pName]["cycle"] is not empty then
      put item 1 of sClip[pName]["cycle"] into tFrom
      put item 2 of sClip[pName]["cycle"] into tTo
   end if
   put 0 into tK
   repeat with f = tFrom to tTo
      add 1 to tK
      Mesh.Define pName & "." & tK, Clip.Mesh(pName, f)
   end repeat
   put tK into sClip[pName]["meshes"]
end Clip.MakeMeshes

-- show the figure with another mesh (topic 14's flip-book)
on Fig.Show pMesh
   global gSceneObjects
   repeat with i = 1 to the number of lines of gSceneObjects
      if word 2 of line i of gSceneObjects is sFig then put pMesh into word 1 of line i of gSceneObjects
   end repeat
end Fig.Show

on Fig.TestKeys pKeys   -- the test hook (topic 06)
   put pKeys into sTestKeys
end Fig.TestKeys

function Fig.Keys
   if sTestKeys is not empty then return sTestKeys
   return the keysDown
end Fig.Keys
