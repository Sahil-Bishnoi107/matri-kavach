import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Referral/Domain/ReferralCase.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralStates.dart';
import 'package:matri_kavach/main.dart' as app;

// Drives the real app through the main flow at watching speed, with captions and tap markers, for screen recording.
void main() {
  IntegrationTestWidgetsFlutterBinding binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets("main flow", (tester) async {
    app.main();
    await hold(tester, 2500);
    print("FLOW_START");
    await hold(tester, 2500);

    Fx fx = Fx();
    fx.attach(tester);
    int total = 12;

    await say(tester, fx, "1/$total", "Matri-Kavach gets a mother in an emergency to the nearest hospital that is actually ready for her.", ms: 4000);
    await say(tester, fx, "2/$total", "The nurse at the village health centre starts here.");
    await tapOn(tester, fx, find.text("PHC Rampur").first);

    await say(tester, fx, "3/$total", "She can see which hospitals checked in tonight and how ready each one is.", ms: 3400);
    await say(tester, fx, "4/$total", "A mother is bleeding heavily after delivery. She taps New emergency.");
    await tapOn(tester, fx, find.text("New emergency"));

    await say(tester, fx, "5/$total", "No diagnosis needed. She taps what she sees.");
    await tapOn(tester, fx, find.text("Heavy bleeding after delivery"));

    await say(tester, fx, "6/$total", "The mother's details. Only the blood group changes where she is sent.", ms: 3200);
    await tapOn(tester, fx, find.text("B+").first);
    await tapOn(tester, fx, find.text("Yes").first);
    await tapOn(tester, fx, find.text("Find ready hospital"));
    await hold(tester, 1500);

    await say(tester, fx, "7/$total", "The app picks the nearest hospital that has everything this emergency needs, and shows why.", ms: 3800);
    await say(tester, fx, "7/$total", "Hospitals missing something are skipped, with the reason. The choice is fixed rules, not AI.", ms: 3800);
    await tapOn(tester, fx, find.text("Send referral"));
    await hold(tester, 1200);

    BuildContext ctx = tester.element(find.byType(MaterialApp));
    ReferralStates rs = BlocProvider.of<ReferralBloc>(ctx).state;
    DistrictStates ds = BlocProvider.of<DistrictBloc>(ctx).state;
    String caseId = (rs as LoadedReferralState).lastCreatedId!;
    ReferralCase c = rs.byId(caseId)!;
    String hospital = (ds as LoadedDistrictState).district.facility(c.primaryId!).name;

    await say(tester, fx, "8/$total", "Sent. $hospital and a backup hospital are asked at the same time, and the 108 ambulance is already moving.", ms: 4200);
    await say(tester, fx, "8/$total", "The hospital has 2 minutes to reply. If it does not, the backup takes over.", ms: 3400);

    await say(tester, fx, "9/$total", "Now the same moment, seen from $hospital's labour room.");
    await tapOn(tester, fx, switchButton());
    await tapOn(tester, fx, find.text("Labour room"));
    await tapOn(tester, fx, find.text(hospital).last);
    await hold(tester, 800);

    await say(tester, fx, "10/$total", "The labour room sees a mother coming, with what she needs. Each shift it checks in by voice, in Hindi or English.", ms: 4200);
    await tapOn(tester, fx, find.text("Reply").first);

    await say(tester, fx, "11/$total", "Blood group, age, arrival time and a keep-ready list. Staff confirm in one tap.", ms: 3600);
    await tapOn(tester, fx, find.text("All ready, send her"));
    await hold(tester, 800);
    await say(tester, fx, "11/$total", "Confirmed. She now shows under mothers coming here, and the team gets ready at the door.", ms: 3400);

    await tapOn(tester, fx, switchButton());
    await tapOn(tester, fx, find.text("PHC Rampur").first);
    await say(tester, fx, "12/$total", "Back at the health centre, the nurse sees the hospital said yes.");
    await tapOn(tester, fx, find.textContaining(caseId).first);
    await say(tester, fx, "12/$total", "Every step is timed and logged, so the district can see where referrals get stuck.", ms: 4000);
    await hold(tester, 2000);
    print("FLOW_END");
  }, timeout: const Timeout(Duration(minutes: 5)));
}

Finder switchButton(){
  return find.byWidgetPredicate((w) => w is SvgPicture && w.bytesLoader is SvgAssetLoader && (w.bytesLoader as SvgAssetLoader).assetName == "assets/svg/ic_switch.svg").first;
}

Future<void> hold(WidgetTester tester,int ms)async{
  int end = DateTime.now().millisecondsSinceEpoch + ms;
  while(DateTime.now().millisecondsSinceEpoch < end){
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> say(WidgetTester tester,Fx fx,String step,String text,{int ms = 2800})async{
  fx.top();
  fx.step.value = step;
  fx.caption.value = text;
  await hold(tester, ms);
  fx.caption.value = null;
  await hold(tester, 400);
}

Future<void> tapOn(WidgetTester tester,Fx fx,Finder f)async{
  await tester.ensureVisible(f);
  await hold(tester, 350);
  fx.top();
  fx.count++;
  fx.tap.value = (tester.getCenter(f), fx.count);
  await hold(tester, 700);
  await tester.tap(f, warnIfMissed: false);
  await hold(tester, 300);
  fx.tap.value = null;
  await hold(tester, 900);
}

class Fx{
  ValueNotifier<String?> caption = ValueNotifier(null);
  ValueNotifier<String> step = ValueNotifier("");
  ValueNotifier<(Offset, int)?> tap = ValueNotifier(null);
  int count = 0;
  late OverlayState ov;
  late OverlayEntry entry;

  void attach(WidgetTester tester){
    ov = tester.state<NavigatorState>(find.byType(Navigator).first).overlay!;
    entry = OverlayEntry(builder: (_) => FxLayer(fx: this));
    ov.insert(entry);
  }

  void top(){
    entry.remove();
    ov.insert(entry);
  }
}

class FxLayer extends StatelessWidget {
  final Fx fx;
  const FxLayer({super.key,required this.fx});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            ValueListenableBuilder<(Offset, int)?>(
              valueListenable: fx.tap,
              builder: (context, t, _) {
                if(t == null){return const SizedBox();}
                return Positioned(
                  left: t.$1.dx - 32,top: t.$1.dy - 32,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(t.$2),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 650),
                    builder: (context, v, _) => Transform.scale(
                      scale: 1.5 - v*0.6,
                      child: Container(height: 64,width: 64,decoration: BoxDecoration(shape: BoxShape.circle,color: const Color(0xFFD97706).withValues(alpha: 0.22),border: Border.all(color: const Color(0xFFD97706),width: 3)),),
                    ),
                  ),
                );
              },
            ),
            ValueListenableBuilder<String?>(
              valueListenable: fx.caption,
              builder: (context, text, _) {
                return Positioned(
                  left: 16,right: 16,bottom: MediaQuery.of(context).padding.bottom + 96,
                  child: AnimatedOpacity(
                    opacity: text == null ? 0 : 1,
                    duration: const Duration(milliseconds: 300),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      decoration: BoxDecoration(color: const Color(0xFF14532D).withValues(alpha: 0.96),borderRadius: BorderRadius.circular(12),boxShadow: const [BoxShadow(color: Color(0x40000000),blurRadius: 18,offset: Offset(0, 6))]),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(fx.step.value,style: const TextStyle(fontFamily: "Urbanist",color: Color(0xFFFBBF24),fontWeight: FontWeight.w700,fontSize: 13,letterSpacing: 1),),
                          const SizedBox(height: 4,),
                          Text(text ?? "",style: const TextStyle(fontFamily: "Urbanist",color: Colors.white,fontWeight: FontWeight.w600,fontSize: 18,height: 1.3),),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
