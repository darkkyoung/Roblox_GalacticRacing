# Passage sound bank — source, use and permissions

The place creates ordinary client-side Sound objects in SoundService/GR_PassageAudio. No writer, microphone, HTTP fetch, API access switch or numeric catalog ID is required for the bundled-resource path. **Audible output has not been verified in Roblox.** These are compatibility cues; the supplied original WAVs are not embedded Roblox assets.

| Bus | FoundryCues Sound names | Use |
|---|---|---|
| Engine | Engine | Idle/velocity pitch, turbine; pitch and high-frequency loss under cover |
| SFX | Burn, Boost, Launch, Count, Gate, Impact, Land, UI, Finish, Test | Thrust loop, pulse/onset and discrete events, diagnostic |
| Ambience | Copper, Metro, Fjord | Per-course loop with covered/open dynamics |
| Music | Music | Optional loop; muted by default. Without an installed loop, a quiet sequenced bundled tone. |

**Original material.** Passage-Stems.zip contains 15 mono 16-bit PCM 24 kHz WAVs. Recreate/edit with `python3 scripts/passage_waves.py`. All waveforms are synthesized by this repository's script; no samples from third parties. The project owner can edit, import and use these originals for FILAMENT. No Roblox sound binaries are redistributed.

**Built-in path evidence.** Inspected the official [Windows Studio content package](https://setup.rbxcdn.com/version-1c723b482cbb4ba4-content-sounds.zip), SHA256 `5a3aae5657899b6452004f3f43f122cb6c166c99b7261efbeb965da906626ed8`. Paths used under `rbxasset://sounds/`: action_falling.ogg, action_get_up.mp3, volume_slider.ogg, action_jump.mp3, action_jump_land.mp3, impact_explosion_03.mp3. In the [earlier package](https://setup.rbxcdn.com/version-d0e8cfcd943d4ae2-content-sounds.zip), SHA256 `c21c2ef75edef71ea53dd1fed5470cfa3d513d22f8cdfdf2431e43fe8ff4c95a`, the falling resource was action_falling.mp3. The mixer tries that variant after a load timeout. File presence is not proof of device output, permission for another experience or continuing availability. Built-in sounds belong to Roblox and are referenced in place only.

**Owner workflow for higher fidelity (optional, not performed).** In an owner-authorized private test experience, import the WAVs via Asset Manager or Creator Dashboard under the intended owner/group. Under each audio asset's Permissions, grant that experience access if necessary and wait for moderation. Create Folder `ReplicatedStorage/FoundryCues` and add Sound children named exactly as above, with SoundId set to the actual approved rbxassetid URI. Restart Play. No need to move these objects into SoundService or enable Playing: the mixer copies only the approved URI into its own local bank. It will use a built-in if a registered cue fails to load; retest single-shot cues after fallback. Tune from K; defaults are 80/80/75/55/0. No accounts, asset uploads or permission changes were made as part of this delivery.

**Diagnosis.** K → 음향 믹서 → 테스트 소리. Check engine/test source (registered vs built-in vs unloaded), last cue, loudness and missing count. On a missing requested resource look for `[GR_AUDIO]` in *client* Output. A successful load or nonzero meter is not proof of audible output. Check Studio/Roblox master volume, OS mixer, selected speakers/headphones and experience permission. All sliders/session mute apply downstream of source selection; there is no dependency on visual FX settings. A missing voice should not stop the race.

References: [Audio assets](https://create.roblox.com/docs/audio/assets), [Sound](https://create.roblox.com/docs/reference/engine/classes/Sound), [AudioStreamWriter](https://create.roblox.com/docs/reference/engine/classes/AudioStreamWriter).
