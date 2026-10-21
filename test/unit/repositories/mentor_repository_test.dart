import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/models/paginated_result.dart';
import 'package:omundu/core/network/api_client.dart';
import 'package:omundu/core/network/api_exceptions.dart';
import 'package:omundu/features/mentorship/model/session_model.dart';
import 'package:omundu/repositories/mentor_repository.dart';

// ============================================
// FAKES
// ============================================

class FakeApiClient extends Fake implements ApiClient {
  Response? _nextResponse;
  ApiException? _nextError;
  String? lastPath;
  Map<String, dynamic>? lastQueryParameters;
  dynamic lastData;

  void setNextResponse(Response response) {
    _nextResponse = response;
    _nextError = null;
  }

  void setNextError(ApiException error) {
    _nextError = error;
    _nextResponse = null;
  }

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    lastPath = path;
    lastQueryParameters = queryParameters;
    if (_nextError != null) throw _nextError!;
    return _nextResponse! as Response<T>;
  }

  @override
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    lastPath = path;
    lastData = data;
    if (_nextError != null) throw _nextError!;
    return _nextResponse! as Response<T>;
  }

  @override
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    lastPath = path;
    lastData = data;
    if (_nextError != null) throw _nextError!;
    return _nextResponse! as Response<T>;
  }

  @override
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    lastPath = path;
    if (_nextError != null) throw _nextError!;
    return _nextResponse! as Response<T>;
  }
}

void main() {
  late MentorRepository mentorRepository;
  late FakeApiClient fakeApiClient;

  final sampleMenteeJson = {
    'id': 'mentee-1',
    'fullName': 'Amina Bello',
    'age': 15,
    'schoolStatus': 'ENROLLED',
    'schoolName': 'GHS Buea',
    'grade': 'Form 4',
    'notes': 'Promising student',
    'mentorId': 'mentor-1',
    'createdAt': '2024-01-01T00:00:00.000',
    'updatedAt': '2024-01-01T00:00:00.000',
  };

  setUp(() {
    fakeApiClient = FakeApiClient();
    mentorRepository = MentorRepository(apiClient: fakeApiClient);
  });

  // ============================================
  // REAL ENDPOINTS (backed by Django API)
  // ============================================

  group('getMyProfile', () {
    test('returns UserModel on success', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'id': 'mentor-1',
            'phone': '+237612345678',
            'displayName': 'Dr. Sarah',
            'role': 'MENTOR',
            'createdAt': '2024-01-01T00:00:00.000',
            'updatedAt': '2024-01-01T00:00:00.000',
          },
        ),
      );

      final user = await mentorRepository.getMyProfile();
      expect(user.id, 'mentor-1');
      expect(user.displayName, 'Dr. Sarah');
    });

    test('rethrows ApiException', () async {
      fakeApiClient.setNextError(const UnauthorizedException());
      expect(
        () => mentorRepository.getMyProfile(),
        throwsA(isA<UnauthorizedException>()),
      );
    });
  });

  group('getOnboardingMentorCandidates', () {
    test(
      'passes locality and GPS coordinates for proximity matching',
      () async {
        fakeApiClient.setNextResponse(
          Response(
            requestOptions: RequestOptions(),
            statusCode: 200,
            data: [
              {
                'mentor_profile_id': 'mentor-profile-1',
                'display_name': 'Grace Mentor',
                'photo_url': 'https://assets.example/grace.jpg',
                'village_name': 'Douala',
                'mentee_count': 2,
              },
            ],
          ),
        );

        final candidates = await mentorRepository.getOnboardingMentorCandidates(
          query: 'Grace',
          locality: 'Douala',
          latitude: 4.0511,
          longitude: 9.7679,
        );

        expect(candidates, hasLength(1));
        expect(candidates.first.mentorProfileId, 'mentor-profile-1');
        expect(candidates.first.photoUrl, 'https://assets.example/grace.jpg');
        expect(fakeApiClient.lastQueryParameters!['query'], 'Grace');
        expect(fakeApiClient.lastQueryParameters!['locality'], 'Douala');
        expect(fakeApiClient.lastQueryParameters!['latitude'], 4.0511);
        expect(fakeApiClient.lastQueryParameters!['longitude'], 9.7679);
        expect(fakeApiClient.lastQueryParameters!['limit'], 20);
      },
    );
  });

  group('getMentees', () {
    test('returns paginated list of mentees', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'results': [sampleMenteeJson],
            'count': 1,
            'next': null,
            'previous': null,
          },
        ),
      );

      final result = await mentorRepository.getMentees();
      expect(result.items.length, 1);
      expect(result.totalCount, 1);
      expect(result.hasNextPage, isFalse);
      expect(result.items.first.fullName, 'Amina Bello');
    });

    test('passes search query parameter', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {'results': [], 'count': 0, 'next': null, 'previous': null},
        ),
      );

      await mentorRepository.getMentees(search: 'Amina');
      expect(fakeApiClient.lastQueryParameters!['search'], 'Amina');
    });

    test('rethrows ApiException', () async {
      fakeApiClient.setNextError(const ServerException());
      expect(
        () => mentorRepository.getMentees(),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('addMentee', () {
    test('creates and returns a mentee', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 201,
          data: sampleMenteeJson,
        ),
      );

      final mentee = await mentorRepository.addMentee(
        fullName: 'Amina Bello',
        age: 15,
        schoolStatus: 'ENROLLED',
        schoolName: 'GHS Buea',
        grade: 'Form 4',
      );

      expect(mentee.fullName, 'Amina Bello');
      expect(fakeApiClient.lastData['first_name'], 'Amina');
      expect(fakeApiClient.lastData['last_name'], 'Bello');
      expect(fakeApiClient.lastData['school_status'], 'ENROLLED');
    });
  });

  group('getMenteeDetail', () {
    test('returns mentee by ID', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: sampleMenteeJson,
        ),
      );

      final mentee = await mentorRepository.getMenteeDetail('mentee-1');
      expect(mentee.id, 'mentee-1');
      expect(mentee.fullName, 'Amina Bello');
    });

    test('rethrows NotFoundException', () async {
      fakeApiClient.setNextError(const NotFoundException());
      expect(
        () => mentorRepository.getMenteeDetail('nonexistent'),
        throwsA(isA<NotFoundException>()),
      );
    });
  });

  group('updateMentee', () {
    test('patches and returns updated mentee', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {...sampleMenteeJson, 'notes': 'Updated notes'},
        ),
      );

      final mentee = await mentorRepository.updateMentee('mentee-1', {
        'notes': 'Updated notes',
      });
      expect(mentee.notes, 'Updated notes');
      expect(fakeApiClient.lastData['notes'], 'Updated notes');
    });

    test('sends a blank school name instead of null', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {...sampleMenteeJson, 'estimatedAge': 23, 'schoolName': ''},
        ),
      );

      await mentorRepository.updateMentee('mentee-1', {
        'full_name': 'Awa Ngono',
        'age': 23,
        'school_name': null,
      });

      expect(fakeApiClient.lastData['estimated_age'], 23);
      expect(fakeApiClient.lastData['first_name'], 'Awa');
      expect(fakeApiClient.lastData['last_name'], 'Ngono');
      expect(fakeApiClient.lastData['school_name'], '');
    });
  });

  group('getSupervisionLinks', () {
    test('returns list from array response', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: [
            {
              'id': 'link-1',
              'mentorId': 'mentor-1',
              'parentMentorId': 'chief-1',
              'createdAt': '2024-01-01T00:00:00.000',
            },
          ],
        ),
      );

      final links = await mentorRepository.getSupervisionLinks();
      expect(links.length, 1);
      expect(links.first.id, 'link-1');
    });

    test('returns list from paginated response', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'results': [
              {
                'id': 'link-1',
                'mentorId': 'mentor-1',
                'parentMentorId': 'chief-1',
                'createdAt': '2024-01-01T00:00:00.000',
              },
            ],
            'count': 1,
          },
        ),
      );

      final links = await mentorRepository.getSupervisionLinks();
      expect(links.length, 1);
    });
  });

  // ============================================
  // UNSUPPORTED API SURFACES
  // ============================================

  group('getMentors', () {
    test(
      'fails explicitly because endpoint is outside current API contract',
      () async {
        await expectLater(
          mentorRepository.getMentors(),
          throwsA(isA<ApiException>()),
        );
      },
    );
  });

  group('getMentorDetail', () {
    test(
      'fails explicitly because endpoint is outside current API contract',
      () async {
        await expectLater(
          mentorRepository.getMentorDetail('mentor-1'),
          throwsA(isA<ApiException>()),
        );
      },
    );
  });

  group('getSessions', () {
    test(
      'fails explicitly because endpoint is outside current API contract',
      () async {
        await expectLater(
          mentorRepository.getSessions(status: SessionStatus.scheduled),
          throwsA(isA<ApiException>()),
        );
      },
    );
  });

  group('bookSession', () {
    test(
      'fails explicitly because endpoint is outside current API contract',
      () async {
        await expectLater(
          mentorRepository.bookSession(
            mentorId: 'mentor-1',
            title: 'Career Guidance',
            scheduledAt: DateTime(2024, 6, 20, 14),
            description: 'Discuss career paths',
          ),
          throwsA(isA<ApiException>()),
        );
      },
    );
  });

  group('cancelSession', () {
    test(
      'fails explicitly because endpoint is outside current API contract',
      () async {
        await expectLater(
          mentorRepository.cancelSession('session-1'),
          throwsA(isA<ApiException>()),
        );
      },
    );
  });

  group('rateSession', () {
    test(
      'fails explicitly because endpoint is outside current API contract',
      () async {
        await expectLater(
          mentorRepository.rateSession(sessionId: 'session-1', rating: 5),
          throwsA(isA<ApiException>()),
        );
      },
    );
  });

  group('PaginatedResult', () {
    test('creates with required fields', () {
      const result = PaginatedResult<String>(
        items: ['a', 'b'],
        totalCount: 10,
        hasNextPage: true,
        hasPreviousPage: false,
      );
      expect(result.items, ['a', 'b']);
      expect(result.totalCount, 10);
      expect(result.hasNextPage, isTrue);
      expect(result.hasPreviousPage, isFalse);
    });
  });
}
