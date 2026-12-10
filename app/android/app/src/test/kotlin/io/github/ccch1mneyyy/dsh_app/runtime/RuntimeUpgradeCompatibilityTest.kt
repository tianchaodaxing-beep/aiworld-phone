package io.github.ccch1mneyyy.dsh_app.runtime

import java.io.File
import java.nio.file.Files
import java.security.MessageDigest
import org.json.JSONArray
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.*
import org.junit.Test

class RuntimeUpgradeCompatibilityTest {
    private val base = Files.createTempDirectory("upgrade-compatibility").toFile()
    private val abi = "arm64-v8a"
    private fun descriptor(id: String = "a".repeat(64)) = JSONObject()
        .put("schema", 1).put("baseId", id).put("ubuntuVersion", "24.04.5").put("paths", JSONArray(ENGINE_PATHS))
    private fun info(version: String, layered: Boolean = true): JSONObject = JSONObject()
        .put("runtimeVersion", version).put("abi", abi).put("ubuntuVersion", "24.04.5")
        .apply { if (layered) put("upgrade", descriptor()) }
    private val next = info("new")

    @After fun cleanup() { base.deleteRecursively() }

    private fun write(path: String, text: String) = File(base, path).apply { parentFile!!.mkdirs(); writeText(text) }
    private fun installed(layered: Boolean = true) {
        write("rootfs/etc/dsh-app/runtime.json", info("old", layered).toString())
        write("staging/etc/dsh-app/runtime.json", next.toString())
        for (tree in listOf("rootfs", "staging")) {
            write("$tree/etc/os-release", "ID=ubuntu\nVERSION_ID=\"24.04\"\n")
            write("$tree/opt/python/bin/python3", "same python binary")
        }
        write("rootfs/usr/bin/gh", "user tool")
        write("rootfs/var/lib/dpkg/status", "user packages")
        write("rootfs.version", "old")
    }
    private fun check() = checkEngineCompatibility(base, next, "new", abi)
    private fun rejected(reason: String) {
        val error = assertThrows(RuntimeUpgradeBlocked::class.java) { check() }
        assertEquals("runtime_upgrade_blocked:$reason", error.message)
        assertEquals("old", File(base, "rootfs.version").readText())
        assertEquals("user tool", File(base, "rootfs/usr/bin/gh").readText())
        assertEquals("user packages", File(base, "rootfs/var/lib/dpkg/status").readText())
    }

    @Test fun sameSystemAllowsIndependentEngineVersions() {
        installed()
        assertEquals("a".repeat(64), check().baseId)
    }

    @Test fun legacyRuntimeIsAdoptedWithoutReplacingItsSystemOrPythonPackages() {
        installed(layered = false)
        write("rootfs/opt/python/lib/site-packages/custom.py", "user pip package")
        assertEquals(ENGINE_PATHS, check().paths)
        assertEquals("user pip package", File(base, "rootfs/opt/python/lib/site-packages/custom.py").readText())
    }

    @Test fun changedFactorySystemStopsWithoutResetting() {
        installed()
        write("rootfs/etc/dsh-app/runtime.json", info("old").put("upgrade", descriptor("b".repeat(64))).toString())
        rejected("base")
    }

    @Test fun wrongAbiOrUserDistributionUpgradeIsNotSilentlyAccepted() {
        installed()
        write("rootfs/etc/dsh-app/runtime.json", info("old").put("abi", "x86_64").toString())
        rejected("base")
        installed()
        write("rootfs/etc/os-release", "ID=ubuntu\nVERSION_ID=26.04\n")
        rejected("base")
    }

    @Test fun legacyPythonOrUbuntuMismatchRequiresBackupAndMigration() {
        installed(layered = false)
        write("rootfs/opt/python/bin/python3", "different binary")
        rejected("base")
        installed(layered = false)
        write("rootfs/etc/dsh-app/runtime.json", info("old", false).put("ubuntuVersion", "24.04.4").toString())
        rejected("base")
    }

    @Test fun unknownMissingOrInconsistentManifestsNeverFallBackToFullRootfsReplacement() {
        installed()
        write("rootfs/etc/dsh-app/runtime.json", "not JSON")
        rejected("manifest")
        installed()
        next.getJSONObject("upgrade").put("schema", 99)
        rejected("manifest")
        next.put("upgrade", descriptor())
        write("staging/etc/dsh-app/runtime.json", info("wrong-version").toString())
        rejected("manifest")
        File(base, "rootfs/etc/dsh-app/runtime.json").delete()
        rejected("manifest")
    }

    @Test fun interruptedOldRootfsSwapIsPreservedForRecoveryInsteadOfBeingWiped() {
        installed()
        write("home.carry/user", "carried home")
        rejected("legacy_interrupted")
        assertEquals("carried home", File(base, "home.carry/user").readText())
    }

    private fun baseCompatibility(python: Any = pythonSha()) = JSONObject().put("schema", 1)
        .put("osRelease", JSONObject().put("ID", "ubuntu").put("VERSION_ID", "24.04"))
        .put("python3Sha256", python)

    private fun pythonSha() = MessageDigest.getInstance("SHA-256")
        .digest("same python binary".toByteArray()).joinToString("") { "%02x".format(it) }

    private fun layeredAssets(legacy: Boolean = false) {
        installed(layered = !legacy)
        next.put("schema", 2).put("baseCompatibility", baseCompatibility())
        write("staging/etc/dsh-app/runtime.json", next.toString())
        File(base, "staging/etc/os-release").delete()
        File(base, "staging/opt/python").deleteRecursively()
    }

    @Test fun engineOnlyStagingUsesDeclaredBaseAndPreservesInstalledSystem() {
        layeredAssets()
        assertEquals(ENGINE_PATHS, check().paths)
        assertFalse(File(base, "staging/etc/os-release").exists())
        assertFalse(File(base, "staging/opt/python").exists())
        assertEquals("user packages", File(base, "rootfs/var/lib/dpkg/status").readText())
    }

    @Test fun legacyAdoptionComparesInstalledPythonWithTheLayerDescriptor() {
        layeredAssets(legacy = true)
        assertEquals("a".repeat(64), check().baseId)
        write("rootfs/opt/python/bin/python3", "changed python")
        rejected("base")
    }

    @Test fun absentPythonDescriptorDoesNotBypassLegacyAdoption() {
        layeredAssets(legacy = true)
        next.put("baseCompatibility", baseCompatibility(JSONObject.NULL))
        write("staging/etc/dsh-app/runtime.json", next.toString())
        File(base, "rootfs/opt/python").deleteRecursively()
        rejected("base")
    }

    @Test fun layerDescriptorsMustMatchAndContainTheirPythonField() {
        layeredAssets()
        val shipped = JSONObject(next.toString())
        shipped.getJSONObject("baseCompatibility").put("python3Sha256", "b".repeat(64))
        write("staging/etc/dsh-app/runtime.json", shipped.toString())
        rejected("manifest")
        next.getJSONObject("baseCompatibility").remove("python3Sha256")
        write("staging/etc/dsh-app/runtime.json", next.toString())
        rejected("manifest")
    }

    @Test fun layeredUpgradeStillRejectsChangedInstalledBase() {
        layeredAssets()
        write("rootfs/etc/os-release", "ID=ubuntu\nVERSION_ID=26.04\n")
        rejected("base")
        layeredAssets()
        write("rootfs/etc/dsh-app/runtime.json", info("old").put("upgrade", descriptor("b".repeat(64))).toString())
        rejected("base")
    }

    @Test fun firstInstallChecksBothExtractedLayersBeforeActivation() {
        layeredAssets()
        write("staging/etc/os-release", "ID=ubuntu\nVERSION_ID=24.04\n")
        write("staging/opt/python/bin/python3", "same python binary")
        val staging = File(base, "staging")
        checkLayeredFirstInstall(staging, next, "new", abi)
        write("staging/opt/python/bin/python3", "wrong base payload")
        assertEquals("runtime_upgrade_blocked:base", assertThrows(RuntimeUpgradeBlocked::class.java) {
            checkLayeredFirstInstall(staging, next, "new", abi)
        }.message)
    }

    @Test fun explicitNoPythonDevelopmentLayersOnlyAllowAbsenceOnFirstInstall() {
        layeredAssets()
        next.put("baseCompatibility", baseCompatibility(JSONObject.NULL))
        write("staging/etc/dsh-app/runtime.json", next.toString())
        write("staging/etc/os-release", "ID=ubuntu\nVERSION_ID=24.04\n")
        val staging = File(base, "staging")
        checkLayeredFirstInstall(staging, next, "new", abi)
        write("staging/opt/python/bin/python3", "unexpected python")
        assertEquals("runtime_upgrade_blocked:base", assertThrows(RuntimeUpgradeBlocked::class.java) {
            checkLayeredFirstInstall(staging, next, "new", abi)
        }.message)
    }

    private fun descriptorWithAccepts(
        id: String = "a".repeat(64),
        accepts: List<String> = listOf("b".repeat(64)),
        ubuntu: String = "24.04.5",
    ) = JSONObject()
        .put("schema", 1).put("baseId", id).put("ubuntuVersion", ubuntu)
        .put("paths", JSONArray(ENGINE_PATHS)).put("acceptsBaseIds", JSONArray(accepts))

    private fun setupAllowListedUpgrade(layered: Boolean = false, oldBaseId: String = "b".repeat(64)) {
        base.deleteRecursively()
        base.mkdirs()
        installed(layered = true)
        write("rootfs/etc/dsh-app/runtime.json", info("old").put("upgrade", descriptor(oldBaseId)).toString())
        val upgraded = info("new").put("upgrade", descriptorWithAccepts("a".repeat(64), listOf("b".repeat(64))))
        if (layered) {
            upgraded.put("schema", 2).put("baseCompatibility", baseCompatibility())
            File(base, "staging/etc/os-release").delete()
            File(base, "staging/opt/python").deleteRecursively()
        }
        next.keys().asSequence().toList().forEach { next.remove(it) }
        upgraded.keys().forEach { key -> next.put(key, upgraded.get(key)) }
        write("staging/etc/dsh-app/runtime.json", next.toString())
    }

    @Test fun allowListedPreviousBaseIdPassesForSingleArchiveAndLayeredUpgrades() {
        for (layered in listOf(false, true)) {
            setupAllowListedUpgrade(layered = layered)
            val spec = check()
            assertEquals("a".repeat(64), spec.baseId)
            assertEquals(listOf("b".repeat(64)), spec.acceptsBaseIds)
            assertEquals(ENGINE_PATHS, spec.paths)
        }
    }

    @Test fun allowListedPreviousBaseIdStillRejectsAbiOsUbuntuOrPythonMismatch() {
        setupAllowListedUpgrade(layered = false)
        write("rootfs/etc/dsh-app/runtime.json",
            info("old").put("abi", "x86_64").put("upgrade", descriptor("b".repeat(64))).toString())
        rejected("base")

        setupAllowListedUpgrade(layered = false)
        write("rootfs/etc/os-release", "ID=ubuntu\nVERSION_ID=26.04\n")
        rejected("base")

        setupAllowListedUpgrade(layered = false)
        write("rootfs/etc/os-release", "ID=debian\nVERSION_ID=24.04\n")
        rejected("base")

        setupAllowListedUpgrade(layered = false)
        write("rootfs/etc/dsh-app/runtime.json",
            info("old").put("ubuntuVersion", "24.04.4").put("upgrade", descriptor("b".repeat(64))).toString())
        rejected("base")

        setupAllowListedUpgrade(layered = false)
        write("rootfs/etc/dsh-app/runtime.json",
            info("old").put("upgrade", descriptor("b".repeat(64)).put("ubuntuVersion", "24.04.4")).toString())
        rejected("base")

        setupAllowListedUpgrade(layered = false)
        write("rootfs/opt/python/bin/python3", "different python binary")
        rejected("base")

        setupAllowListedUpgrade(layered = true)
        write("rootfs/opt/python/bin/python3", "different python binary")
        rejected("base")

        setupAllowListedUpgrade(layered = true)
        next.put("baseCompatibility", baseCompatibility(JSONObject.NULL))
        write("staging/etc/dsh-app/runtime.json", next.toString())
        File(base, "rootfs/opt/python").deleteRecursively()
        rejected("base")
    }

    @Test fun unlistedPreviousBaseIdIsStillRejectedEvenWhenAllowListIsPresent() {
        for (layered in listOf(false, true)) {
            setupAllowListedUpgrade(layered = layered, oldBaseId = "c".repeat(64))
            rejected("base")
        }
    }

    @Test fun mismatchedOrMalformedAllowListBetweenManifestAndShippedRuntimeThrowsManifest() {
        setupAllowListedUpgrade(layered = false)
        write("staging/etc/dsh-app/runtime.json",
            info("new").put("upgrade", descriptorWithAccepts("a".repeat(64), listOf("c".repeat(64)))).toString())
        rejected("manifest")

        setupAllowListedUpgrade(layered = false)
        write("staging/etc/dsh-app/runtime.json", info("new").toString())
        rejected("manifest")

        setupAllowListedUpgrade(layered = false)
        write("staging/etc/dsh-app/runtime.json",
            info("new").put("upgrade", descriptorWithAccepts("a".repeat(64), emptyList())).toString())
        rejected("manifest")

        for (bad in listOf<Any>(
            "not-an-array",
            JSONObject.NULL,
            JSONArray(listOf(123)),
            JSONArray(listOf("not-a-sha")),
            JSONArray(listOf("A".repeat(64))),
            JSONArray(listOf("a".repeat(64))),
            JSONArray(listOf("b".repeat(64), "b".repeat(64))),
        )) {
            setupAllowListedUpgrade(layered = false)
            next.getJSONObject("upgrade").put("acceptsBaseIds", bad)
            write("staging/etc/dsh-app/runtime.json", next.toString())
            rejected("manifest")
        }
    }

    @Test fun realPublishedV146RuntimeJsonBlockedWithoutAllowListAndAllowedWithV149AllowList() {
        val v146RuntimeText = javaClass.getResourceAsStream("/runtime/v1.4.6-runtime.json")!!
            .bufferedReader().use { it.readText() }
        val v146 = JSONObject(v146RuntimeText)
        val v146BaseId = "4e5b05dadfef6bb2a6dbd00872ec8309320b1fc9c12b922d7a50157d6737fc38"
        val v148BaseId = "6638709bdca19d497ccfa4cfb2cb01247dd9c93fabf88e4a14d9b8d29f2c72de"
        assertEquals(v146BaseId, v146.getJSONObject("upgrade").getString("baseId"))

        fun preparePhone(nextRuntime: JSONObject) {
            base.deleteRecursively()
            base.mkdirs()
            val directories = setOf("opt/dsh", "opt/node", "opt/dsh-go", "etc/dsh-app", "usr/local/lib/node_modules/pnpm")
            for (path in ENGINE_PATHS) {
                val suffix = if (path in directories) "/version" else ""
                write("rootfs/$path$suffix", "v1.4.6-engine")
                write("staging/$path$suffix", "v1.4.9-engine")
            }
            write("rootfs/etc/dsh-app/runtime.json", v146RuntimeText)
            write("staging/etc/dsh-app/runtime.json", nextRuntime.toString())
            for (tree in listOf("rootfs", "staging")) {
                write("$tree/etc/os-release", "ID=ubuntu\nVERSION_ID=\"24.04\"\n")
                write("$tree/opt/python/bin/python3", "cpython-3.12.15-aarch64")
            }
            write("rootfs/usr/bin/gh", "user gh")
            write("rootfs/var/lib/dpkg/status", "user dpkg status")
            write("rootfs/opt/python/lib/site-packages/custom.py", "user pip package")
            write("rootfs/root/workspace/project.txt", "user work")
            write("rootfs.version", v146.getString("runtimeVersion"))
        }

        // Reproduce v1.4.8 (new baseId, no acceptsBaseIds): blocks with runtime_upgrade_blocked:base.
        val v148Version = "r15-dsh0.2.2-rc.1-node24.22.1-ubuntu24.04.5-1a29c333d8e5"
        val v148Info = JSONObject(v146RuntimeText)
            .put("runtimeVersion", v148Version)
            .put("upgrade", descriptor(v148BaseId))
        preparePhone(v148Info)
        val blocked = assertThrows(RuntimeUpgradeBlocked::class.java) {
            checkEngineCompatibility(base, v148Info, v148Version, abi)
        }
        assertEquals("runtime_upgrade_blocked:base", blocked.message)

        // With v1.4.9 allow-list containing v1.4.6's baseId: compatibility passes and engine-only upgrade preserves user system.
        val v149Version = "r15-dsh0.2.2-rc.1-node24.22.1-ubuntu24.04.5-phase12test0"
        val v149Info = JSONObject(v146RuntimeText)
            .put("runtimeVersion", v149Version)
            .put("upgrade", descriptorWithAccepts(v148BaseId, listOf(v146BaseId)))
        preparePhone(v149Info)
        val spec = checkEngineCompatibility(base, v149Info, v149Version, abi)
        assertEquals(v148BaseId, spec.baseId)
        assertEquals(listOf(v146BaseId), spec.acceptsBaseIds)
        assertEquals(ENGINE_PATHS, spec.paths)

        EngineUpgrade(base, sync = {}, syncDirectory = {}).activate(v149Version, spec)
        assertEquals(v149Version, File(base, "rootfs.version").readText())
        assertEquals("v1.4.9-engine", File(base, "rootfs/opt/dsh/version").readText())
        assertEquals("user gh", File(base, "rootfs/usr/bin/gh").readText())
        assertEquals("user dpkg status", File(base, "rootfs/var/lib/dpkg/status").readText())
        assertEquals("user pip package", File(base, "rootfs/opt/python/lib/site-packages/custom.py").readText())
        assertEquals("user work", File(base, "rootfs/root/workspace/project.txt").readText())
    }
}
