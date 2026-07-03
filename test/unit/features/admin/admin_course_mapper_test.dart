import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/admin/course_authoring/admin_course_mapper.dart';
import 'package:mentor_her/features/admin/model/admin_models.dart';

void main() {
  test('AdminCourseMapper maps course structure for preview', () {
    const adminCourse = AdminCourseModel(
      id: 'course-1',
      title: 'Test course',
      description: 'Description',
      minGlobalProgress: 65,
      minPassScore: 80,
      rewardGerms: 100,
      isCertificationCourse: true,
      requiredForMentorCertification: false,
      isPublished: false,
      sectionCount: 1,
      moduleCount: 1,
      sections: [
        AdminSectionModel(
          id: 'section-1',
          title: 'Section 1',
          description: 'Section desc',
          orderIndex: 1,
          moduleCount: 1,
          modules: [
            AdminModuleModel(
              id: 'module-1',
              title: 'Module 1',
              type: 'TEXT_ARTICLE',
              assetProvider: '',
              assetStatus: '',
              originalFilename: '',
              mimeType: '',
              textContent: '# Hello',
              fileSize: 0,
              externalAssetId: '',
              orderIndex: 1,
              durationMinutes: 5,
            ),
          ],
          quiz: AdminQuizModel(
            id: '',
            quizType: '',
            minPassScore: 0,
            questionCount: 0,
            questions: [],
          ),
        ),
      ],
      finalQuiz: AdminQuizModel(
        id: '',
        quizType: '',
        minPassScore: 0,
        questionCount: 0,
        questions: [],
      ),
      validation: AdminCourseValidationModel(
        isComplete: false,
        canPublish: false,
        issues: [],
      ),
    );

    final mapped = AdminCourseMapper.toCourse(adminCourse);
    expect(mapped.title, 'Test course');
    expect(mapped.sections.length, 1);
    expect(mapped.sections.first.modules.first.textContent, '# Hello');
  });
}
