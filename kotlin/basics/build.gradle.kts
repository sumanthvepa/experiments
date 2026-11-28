tasks.register("basics") {
    group = "build"
    description = "Builds the basics project"
    dependsOn(project(":basics").tasks.named("build"))
}
