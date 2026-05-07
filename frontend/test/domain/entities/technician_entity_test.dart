import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/domain/entities/technician/technician_entity.dart';
import 'package:fixit/domain/value_objects/technician_id.dart';
import 'package:fixit/domain/value_objects/expert_score.dart';
import 'package:fixit/domain/value_objects/subscription_type.dart';

void main() {
  group('TechnicianEntity', () {
    final testTechnician = TechnicianEntity(
      id: TechnicianId('tech-001'),
      name: 'John Technician',
      email: 'john@tech.com',
      photoUrl: 'https://example.com/photo.jpg',
      specialties: const ['Electrical', 'Plumbing'],
      certifications: const ['CERT-001', 'CERT-002'],
      expertScore: const ExpertScore(rating: 4.5, totalJobs: 100, completedOnTime: 95),
      subscriptionType: SubscriptionType.premium,
      isPublic: true,
      favoriteTechnicians: const [TechnicianId('tech-002')],
    );

    test('should create with required fields', () {
      expect(testTechnician.id.value, equals('tech-001'));
      expect(testTechnician.name, equals('John Technician'));
      expect(testTechnician.email, equals('john@tech.com'));
    });

    test('isAvailable returns true when not free subscription', () {
      expect(testTechnician.isAvailable, isTrue);
      final freeTechnician = testTechnician.copyWith(subscriptionType: SubscriptionType.free);
      expect(freeTechnician.isAvailable, isFalse);
    });

    test('copyWith creates new instance with updated fields', () {
      final copy = testTechnician.copyWith(name: 'Updated Name');
      expect(copy.name, equals('Updated Name'));
      expect(copy.id, equals(testTechnician.id));
      expect(copy.email, equals(testTechnician.email));
    });

    test('copyWith preserves fields when not specified', () {
      final copy = testTechnician.copyWith();
      expect(copy.name, equals(testTechnician.name));
      expect(copy.specialties, equals(testTechnician.specialties));
      expect(copy.expertScore, equals(testTechnician.expertScore));
    });

    test('copyWith can update subscription type', () {
      final copy = testTechnician.copyWith(subscriptionType: SubscriptionType.basic);
      expect(copy.subscriptionType, equals(SubscriptionType.basic));
    });

    test('should handle default values', () {
      final minimalTech = TechnicianEntity(
        id: TechnicianId('tech-min'),
        name: 'Minimal Tech',
        email: 'min@tech.com',
        expertScore: const ExpertScore(rating: 3.0),
      );
      expect(minimalTech.specialties, isEmpty);
      expect(minimalTech.certifications, isEmpty);
      expect(minimalTech.subscriptionType, equals(SubscriptionType.free));
      expect(minimalTech.isPublic, isTrue);
      expect(minimalTech.favoriteTechnicians, isEmpty);
    });

    test('should allow empty specialties and certifications', () {
      final tech = TechnicianEntity(
        id: TechnicianId('tech-empty'),
        name: 'Empty Specialties',
        email: 'empty@tech.com',
        expertScore: const ExpertScore(rating: 1.0),
        specialties: const [],
        certifications: const [],
      );
      expect(tech.specialties, isEmpty);
      expect(tech.certifications, isEmpty);
    });
  });
}