import Foundation
import SwiftData
import Testing
@testable import Curriculum_aki

@Suite("Course Model")
struct CourseTests {
    @Test("Course init sets default values")
    func initSetsDefaults() {
        let course = Course(name: "Math")
        #expect(course.name == "Math")
        #expect(course.instructor == "")
        #expect(course.location == "")
        #expect(course.colorHex == "#4A90D9")
        #expect(course.scheduleItems.isEmpty)
        #expect(course.semester == nil)
    }

    @Test("Course init with custom values")
    func initWithCustomValues() {
        let course = Course(
            name: "Physics",
            instructor: "Dr. Smith",
            location: "Room 202",
            colorHex: "#E74C3C"
        )
        #expect(course.name == "Physics")
        #expect(course.instructor == "Dr. Smith")
        #expect(course.location == "Room 202")
        #expect(course.colorHex == "#E74C3C")
    }

    @Test("Course isValid with valid data")
    func isValidWithValidData() {
        let course = Course(name: "Math", colorHex: "#4A90D9")
        #expect(course.isValid)
    }

    @Test("Course isValid rejects empty name")
    func isValidRejectsEmptyName() {
        let course = Course(name: "  ", colorHex: "#4A90D9")
        #expect(!course.isValid)
    }

    @Test("Course isValid rejects empty string name")
    func isValidRejectsEmptyStringName() {
        let course = Course(name: "", colorHex: "#4A90D9")
        #expect(!course.isValid)
    }

    @Test("Course isValid rejects invalid color hex - no hash prefix")
    func isValidRejectsNoHashPrefix() {
        let course = Course(name: "Math", colorHex: "4A90D9")
        #expect(!course.isValid)
    }

    @Test("Course isValid rejects invalid color hex - wrong length")
    func isValidRejectsWrongLength() {
        let course = Course(name: "Math", colorHex: "#4A90D")
        #expect(!course.isValid)
    }

    @Test("Course isValid rejects invalid color hex - invalid characters")
    func isValidRejectsInvalidHexChars() {
        let course = Course(name: "Math", colorHex: "#GHIJKL")
        #expect(!course.isValid)
    }

    @Test("Course isValid accepts lowercase hex")
    func isValidAcceptsLowercaseHex() {
        let course = Course(name: "Math", colorHex: "#abcdef")
        #expect(course.isValid)
    }

    @Test("Course isValid accepts uppercase hex")
    func isValidAcceptsUppercaseHex() {
        let course = Course(name: "Math", colorHex: "#ABCDEF")
        #expect(course.isValid)
    }

    @Test("Course can be inserted into SwiftData")
    func swiftDataInsertion() throws {
        let testContainer = try TestModelContainer()
        let course = testContainer.createCourse(name: "Data Science")
        try testContainer.context.save()

        let descriptor = FetchDescriptor<Course>(
            predicate: #Predicate { $0.name == "Data Science" }
        )
        let results = try testContainer.context.fetch(descriptor)
        #expect(results.count == 1)
        #expect(results.first?.name == "Data Science")
    }

    @Test("Course createdAt and updatedAt are set on init")
    func timestampsSetOnInit() {
        let before = Date()
        let course = Course(name: "Math")
        let after = Date()

        #expect(course.createdAt >= before)
        #expect(course.createdAt <= after)
        #expect(course.updatedAt >= before)
        #expect(course.updatedAt <= after)
    }
}
