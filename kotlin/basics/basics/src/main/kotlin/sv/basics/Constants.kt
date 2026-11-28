/**
 * @file Constants.kt: Explore constants in Kotlin.
 */
/* -------------------------------------------------------------------
 * Constants.kt: Explore constants in Kotlin.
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

// Identifiers in Kotlin.
// Kotlin supports Unicode characters in identifiers. See the use
// of the reduced Planck's constant symbol (ℏ) below.

// A const val is a compile-time constant. A val can also hold a value
// calculated at run time.

// A compile time constant is one whose value
// is fully determined at compile time. This is indicated with
// 'const val'.

// For example, the reduced Planck constant's value is known at compile
// time, so we can declare it as a const val.

// Because const val values are inlined at compile time, they can only
// be declared at the top level, in an object, or in a companion
// object (not inside functions), can only hold primitive types or
// String, and cannot use function calls or custom getters.

// Note that we are suppressing the warnings from IntelliJ IDEA for
// non-ASCII characters  and the use of 'non-letter' characters in
// top-level property names.

@Suppress("NonAsciiCharacters", "ObjectPropertyName")
const val ℏ = 1.0545718e-34 // Reduced Planck's constant in J.s

// Of course, you can also use a more traditional identifier
const val REDUCED_PLANCK_CONSTANT = 1.0545718e-34

/**
 * Explore constants in Kotlin
 */
fun exploreConstants() {
  println("Exploring constants...")

  // Print a const val value.
  println("Reduced Planck's constant (ℏ) = $ℏ")
  println("REDUCED_PLANCK_CONSTANT = $REDUCED_PLANCK_CONSTANT")

  // Simulate input so the example runs without waiting for the console.
  fun dummyReadLine(): String = "dummy input"

  // A local val can be initialized from a function call. For real input,
  // readlnOrNull() returns null at the end of input.
  // val input = readlnOrNull() ?: "default value"
  val input = dummyReadLine()
  println("The value is $input")

  // You cannot change the value of input once it is initialized.
  // input = "new value" // Error: Val cannot be reassigned.

  println("...finished exploring constants")
}
