package io.github.ccch1mneyyy.dsh_app.pet

import java.io.File

internal object PetRendererFixtures {
    val app = generateSequence(File("").absoluteFile) { it.parentFile }
        .flatMap { sequenceOf(File(it, "app"), it) }
        .first { File(it, "test/pets/fixtures/renderer").isDirectory }

    private val root = File(app, "test/pets/fixtures/renderer")
    fun directory(id: String) = File(root, id)
    fun pack(id: String) = PetPack.parse(File(directory(id), "pack.json").readText())

    val packs = listOf("deepy-whale", "pink-fish", "whale-girl").map(::pack)

    private data class CellBounds(val width: Int, val height: Int, val bounds: FramePx)

    private val bounds by lazy {
        checkNotNull(javaClass.getResourceAsStream("/pet-renderer-alpha-bounds.tsv")).bufferedReader().useLines { lines ->
            lines.filterNot { it.isBlank() || it.startsWith("#") }.associate { row ->
                val columns = row.split('\t')
                val values = columns.drop(2).map(String::toInt)
                check(values.size == 6)
                val (width, height, left, top) = values
                val right = values[4]
                val bottom = values[5]
                (columns[0] to columns[1]) to CellBounds(width, height, FramePx(left, top, right, bottom))
            }
        }
    }

    fun alphaBounds(id: String, animation: PetAnimation): FramePx {
        val cell = bounds.getValue(id to animation.name)
        check(cell.width == animation.frameW && cell.height == animation.frameH)
        return cell.bounds
    }
}
