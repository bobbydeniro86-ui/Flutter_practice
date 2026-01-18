enum Operator { add, subtract, multiply, divide }

class Expression {
  final int a;
  final int b;
  final Operator op;

  const Expression({required this.a, required this.b, required this.op});

  String get symbol => switch (op) {
        Operator.add => '+',
        Operator.subtract => '−',
        Operator.multiply => '×',
        Operator.divide => '÷',
      };

  int get solution => switch (op) {
        Operator.add => a + b,
        Operator.subtract => a - b,
        Operator.multiply => a * b,
        Operator.divide => b == 0 ? 0 : a ~/ b, // Guard division by zero
      };

  @override
  String toString() => '$a $symbol $b';
}
