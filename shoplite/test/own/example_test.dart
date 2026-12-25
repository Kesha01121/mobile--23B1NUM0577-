// Лаборатори 7 — өөрийн тестийн ЖИШЭЭ.
// Энэ файлыг хуулж, өөрчилж, test/own/ хавтсанд нийт ≥ 8 тест болгоно
// (unit ≥ 4, widget ≥ 2, mocktail ≥ 1). Ажиллуулах: flutter test test/own/

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/models/order_status.dart';

void main() {
  test('OrderStatus: pending-ээс delivered хүртэлх дараалал', () {
    // Arrange
    var status = OrderStatus.pending;
    final path = [status];

    // Act
    while (status.next != null) {
      status = status.next!;
      path.add(status);
    }

    // Assert
    expect(path, [
      OrderStatus.pending,
      OrderStatus.paid,
      OrderStatus.shipped,
      OrderStatus.delivered,
    ]);
  });
}
