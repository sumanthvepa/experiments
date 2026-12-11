/**
 * @file Language.kt: A series of notes on the Kotlin programming
 * language, written as a collection of Kotlin packages and files.
 */
/* -------------------------------------------------------------------
 * language.kt: A series of notes on the Kotlin programming
 * language, written as a collection of Kotlin packages and files.
 *
 * Copyright (C) 2024-26 Sumanth Vepa.
 *
 * This program is free software: you can redistribute it and/or
 * modify it under the terms of the GNU General Public License as
 * published by the Free Software Foundation, either version 3 of the
 * License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see
 * <https://www.gnu.org/licenses/>.
 -------------------------------------------------------------------*/
package sv.basics

/*
 * Build and run from the project root, where gradlew is located.
 * Use gradlew.bat on Windows.
 *
 *   ./gradlew build
 *   ./gradlew :basics:run
 *
 * The Gradle wrapper fixes the Gradle version. The version catalog at
 * gradle/libs.versions.toml keeps the Kotlin plugin and Kotlin test
 * library on the same version. The module build file requests a Java 25
 * toolchain, and gradle/gradle-daemon-jvm.properties selects the JVM
 * that runs Gradle itself.
 *
 * When upgrading an existing project, update the relevant build files
 * and wrapper instead of regenerating the project from a template.
 */

/**
 * Run the Kotlin language examples.
 *
 * A Kotlin entry point can be a top-level `fun main()` or
 * `fun main(args: Array<String>)`. The compiler places this top-level
 * function in `LanguageKt`, so the Gradle application plugin uses
 * `sv.basics.LanguageKt` as its main class.
 */
fun main() {
  println("Kotlin version: ${getKotlinVersion()}")
  exploreComments()
  exploreConstants()
}
