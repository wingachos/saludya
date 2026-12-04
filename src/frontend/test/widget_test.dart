import 'package:flutter_test/flutter_test.dart';
import 'package:telemedi_app/main.dart';

void main() {
  testWidgets('SaludYA shows the welcome screen', (tester) async {
    await tester.pumpWidget(const SaludYaApp());

    expect(find.text('SaludYA'), findsOneWidget);
    expect(find.text('Tu salud, nuestra prioridad'), findsOneWidget);
    expect(find.text('Iniciar sesion'), findsOneWidget);
    expect(find.text('Registrate'), findsOneWidget);
  });
}
