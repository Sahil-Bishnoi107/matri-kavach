import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/LabourRoom/Domain/CheckinExtractor.dart';
import 'package:matri_kavach/LabourRoom/Domain/VoiceResult.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceCheckinPage extends StatefulWidget {
  final Map<String, bool?> current;
  const VoiceCheckinPage({super.key,required this.current});

  @override
  State<VoiceCheckinPage> createState() => _VoiceCheckinPageState();
}

class _VoiceCheckinPageState extends State<VoiceCheckinPage> {
  SpeechToText stt = SpeechToText();
  FlutterTts tts = FlutterTts();
  TextEditingController typedController = TextEditingController();
  bool sttReady = false;
  bool listening = false;
  bool hindiMissing = false;
  String locale = "hi_IN";
  String transcript = "";
  // hold to talk: listening is true only while the mic is held; each hold adds to the note
  // heard: every finished piece so far; partial: the piece being spoken now
  String heard = "";
  String partial = "";
  bool restarting = false;
  int failedRestarts = 0;
  String? error;
  CheckinDraft? draft;
  

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  @override
  void dispose() {
    stt.cancel();
    tts.stop();
    typedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: PageFrame(
        title: "Voice check-in",
        subtitle: "Speak the shift note, then check the list",
        bottom: draft == null ? (transcript.trim().isEmpty || listening ? null : Row(
          children: [
            Expanded(child: BigButton(label: "Clear",color: const Color(0xFF333333),outlined: true,onTap: _onClear,)),
            const SizedBox(width: 10,),
            Expanded(flex: 2,child: BigButton(label: "Check the list",color: const Color(0xFF2E3790),icon: Icons.checklist_rounded,onTap: _onReadNote,)),
          ],
        )) : Column(
          children: [
            BigButton(label: "Confirm",color: const Color(0xFF2E3790),icon: Icons.check_circle_rounded,onTap: _onConfirm,),
            const SizedBox(height: 8,),
            Row(
              children: [
                Expanded(child: BigButton(label: "Edit",color: const Color(0xFF333333),outlined: true,onTap: _onEdit,)),
                const SizedBox(width: 10,),
                Expanded(child: BigButton(label: "Re-record",color: const Color(0xFF2E3790),outlined: true,onTap: _onRerecord,)),
              ],
            ),
          ],
        ),
        child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: width*0.04),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: height*0.022,),
                    if(draft == null) _languageRow(context, locale, _onLocale),
                    if(draft == null && hindiMissing && locale == "hi_IN") _note(context, "Hindi speech isn't set up on this phone. Pick English or type the note."),
                    if(draft == null) SizedBox(height: height*0.03,),
                    if(draft == null) Center(child: _micButton(height, context, listening, _onHoldStart, _onHoldEnd)),
                    if(draft == null) SizedBox(height: height*0.015,),
                    if(draft == null && error == null) Center(child: Text(_hint(),textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF777777),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
                    if(error != null) _note(context, error!),
                    if(draft == null && !listening && transcript.isEmpty) SizedBox(height: height*0.02,),
                    if(draft == null && !listening && transcript.isEmpty) _howToSpeak(context, locale),
                    SizedBox(height: height*0.02,),
                    _transcriptBox(context, transcript),
                    if(draft == null) SizedBox(height: height*0.015,),
                    if(draft == null) _typeBox(context, typedController, _onTypedDone),
                    if(draft != null) SizedBox(height: height*0.015,),
                    if(draft != null) _aiChip(context),
                    if(draft != null) SizedBox(height: height*0.012,),
                    if(draft != null) _readback(context, draft!, widget.current),
                    SizedBox(height: height*0.02,),
                  ],
                ),
              ),
      ),
    );
  }

  Future<void> _initSpeech()async{
    try{
      bool ok = await stt.initialize(onError: _onSpeechError,onStatus: _onSpeechStatus);
      bool mic = ok || await stt.hasPermission;
      // an empty list means the phone did not say, so only a list without Hindi counts as missing
      List<LocaleName> locales = ok ? await stt.locales() : [];
      bool noHindi = locales.isNotEmpty && !locales.any((l) => l.localeId.toLowerCase().startsWith("hi"));
      if(!mounted){return;}
      setState(() {
        sttReady = ok;
        hindiMissing = noHindi;
        if(!mic){error = "Microphone permission is off. Allow it in Settings, or type the note.";}
      });
    }
    catch(e){
      print("Exception occured while starting speech : $e");
    }
  }

  String _hint(){
    if(!sttReady){return tr("Speech not available here: type the note below");}
    if(listening){return tr("Listening... let go to pause");}
    if(transcript.isEmpty){return tr("Hold the mic and speak the shift note");}
    return tr("Hold again to add more, or tap Check the list");
  }

  void _onSpeechError(SpeechRecognitionError e){
    if(!mounted){return;}
    bool silence = e.errorMsg == "error_no_match" || e.errorMsg == "error_speech_timeout" || e.errorMsg == "error_client" || e.errorMsg == "error_busy" || e.errorMsg == "error_recognizer_busy";
    // still held: the phone ended the listen on its own, so listen again
    if(listening && silence && failedRestarts < 5){
      _restart();
      return;
    }
    _keepPartial();
    // a hold with nothing said, after earlier pieces, is not worth an error
    if(silence && heard.isNotEmpty){
      setState(() { listening = false; transcript = heard; });
      return;
    }
    setState(() { listening = false; error = _errorText(e.errorMsg); });
  }

  String _errorText(String code){
    if(code == "error_no_match" || code == "error_speech_timeout"){return "Didn't hear anything. Hold the mic and speak again.";}
    if(code == "error_language_not_supported" || code == "error_language_unavailable"){return "Hindi speech isn't set up on this phone. Pick English or type the note.";}
    if(code.startsWith("error_network") || code == "error_server_disconnected" || code == "error_server"){return "No internet. Connect, or type the note.";}
    if(code == "error_permission" || code == "error_insufficient_permissions"){return "Microphone permission is off. Allow it in Settings, or type the note.";}
    return "Could not hear clearly. Try again or type the note.";
  }

  void _onSpeechStatus(String status){
    if(!mounted){return;}
    if(status == "done" || status == "notListening"){
      if(listening){
        _restart();
        return;
      }
      _keepPartial();
      setState(() { transcript = heard; });
    }
  }

  void _onLocale(String l){
    setState(() {
      locale = l;
      error = null;
    });
  }

  // finger down on the mic: listen and add to what is already there
  Future<void> _onHoldStart()async{
    if(!sttReady || listening || draft != null){return;}
    tts.stop();
    _keepPartial();
    setState(() {
      failedRestarts = 0;
      error = null;
      listening = true;
    });
    await _listen();
    // let go before the phone was ready
    if(!listening){await stt.stop();}
  }

  // finger up: stop this piece; the last words still arrive after stop and are kept
  Future<void> _onHoldEnd()async{
    if(!listening){return;}
    setState(() { listening = false; });
    await stt.stop();
  }

  void _onReadNote(){
    _keepPartial();
    if(heard.trim().isEmpty){return;}
    setState(() { transcript = heard; });
    _extract(transcript);
  }

  void _onClear(){
    setState(() {
      heard = "";
      partial = "";
      transcript = "";
      error = null;
    });
  }

  Future<void> _listen()async{
    await stt.listen(
      onResult: _onSpeechResult,
      listenOptions: SpeechListenOptions(partialResults: true,onDevice: false,listenMode: ListenMode.dictation,localeId: locale,listenFor: const Duration(minutes: 10),pauseFor: const Duration(minutes: 1)),
    );
  }

  // the phone stopped by itself: keep what was said so far and listen again
  Future<void> _restart()async{
    if(restarting){return;}
    restarting = true;
    _keepPartial();
    failedRestarts++;
    await Future.delayed(const Duration(milliseconds: 300));
    restarting = false;
    if(!mounted || !listening || stt.isListening){return;}
    await _listen();
  }

  void _onSpeechResult(SpeechRecognitionResult r){
    String w = r.recognizedWords.trim();
    failedRestarts = 0;
    // a shorter piece that does not carry on the old one means the phone started a new sentence: save the old one first
    if(partial.isNotEmpty && w.length < partial.length && !partial.toLowerCase().startsWith(w.toLowerCase())){_keepPartial();}
    partial = w;
    if(r.finalResult){_keepPartial();}
    setState(() { transcript = "$heard $partial".trim(); });
  }

  void _keepPartial(){
    if(partial.isEmpty){return;}
    heard = "$heard $partial".trim();
    partial = "";
  }

  void _onTypedDone(){
    if(typedController.text.trim().isEmpty){return;}
    setState(() { transcript = typedController.text.trim(); });
    _extract(transcript);
  }

  void _extract(String text){
    CheckinDraft d = CheckinExtractor.extract(text);
    setState(() {
      draft = d;
    });
    _speakBack(d);
  }

  Future<void> _speakBack(CheckinDraft d)async{
    List<String> said = [];
    List<String> notSaid = [];
    for(ChecklistItem it in Checklists.items){
      bool? v = d.items[it.id];
      if(v == null){notSaid.add(it.short);}
      else{said.add("${it.short}: ${v ? "yes" : "no"}");}
    }
    d.bloodUnits.forEach((g, n){ said.add("${g.replaceAll("+", " positive").replaceAll("-", " negative")}: $n units"); });
    if(d.nursesOnDuty != null){said.add("nurses on duty: ${d.nursesOnDuty}");}
    String text = "${said.join(". ")}. Not said: ${notSaid.take(5).join(", ")}${notSaid.length > 5 ? " and ${notSaid.length - 5} more" : ""}.";
    try{
      await tts.setLanguage("en-IN");
      await tts.setSpeechRate(0.5);
      await tts.speak(text);
    }
    catch(e){
      print("Exception occured while reading back : $e");
    }
  }

  void _onConfirm(){
    tts.stop();
    Navigator.pop(context, VoiceResult(draft: draft!,transcript: transcript,confirmed: true));
  }

  void _onEdit(){
    tts.stop();
    Navigator.pop(context, VoiceResult(draft: draft!,transcript: transcript,confirmed: false));
  }

  void _onRerecord(){
    tts.stop();
    setState(() {
      draft = null;
      transcript = "";
      heard = "";
      partial = "";
      typedController.clear();
    });
  }
}

// what to say, with an example in the language picked above
Widget _howToSpeak(BuildContext context,String locale){
  String example = locale == "hi_IN"
      ? "ओटी तैयार है, बेहोशी वाले डॉक्टर नहीं हैं, एचडीयू बेड खाली है, ऑक्सीटोसिन स्टॉक में है, अल्ट्रासाउंड खराब है, बी पॉजिटिव तीन यूनिट, ओ पॉजिटिव दो यूनिट, चार नर्स ड्यूटी पर हैं।"
      : "Theatre is free, anaesthetist is not here, HDU bed free, oxytocin in stock, ultrasound not working, B positive 3 units, O positive 2 units, 4 nurses on duty.";
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    color: const Color(0xFFECEFFD),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr("How to speak"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
        const SizedBox(height: 4,),
        Text(tr("Say each item and whether it is ready or not, with a short pause between them. Then each blood group with its units, and the nurses on duty. Anything you don't say stays as it was."),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13),height: 1.35),),
        const SizedBox(height: 8,),
        Text(tr("For example"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF6B7080),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
        const SizedBox(height: 2,),
        Text("\"$example\"",style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w600,fontStyle: FontStyle.italic,fontSize: Responsive.font(context, 13),height: 1.4),),
      ],
    ),
  );
}

Widget _note(BuildContext context,String text){
  return Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(tr(text),textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFC73E3E),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),),
  );
}

Widget _languageRow(BuildContext context,String locale,void Function(String) onLocale){
  return Row(
    children: [
      Text(tr("Language"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF777777),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
      const Spacer(),
      _langChip(context, "हिंदी / Hinglish", locale == "hi_IN", () => onLocale("hi_IN")),
      const SizedBox(width: 8,),
      _langChip(context, "English", locale == "en_IN", () => onLocale("en_IN")),
    ],
  );
}

Widget _langChip(BuildContext context,String label,bool selected,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.zero,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 7),
      decoration: BoxDecoration(color: selected ? const Color(0xFF2E3790) : Colors.white,borderRadius: BorderRadius.zero,border: Border.all(color: selected ? const Color(0xFF2E3790) : const Color(0xFFE3E6F0))),
      child: Text(tr(label),style: TextStyle(color: selected ? Colors.white : const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
    ),
  );
}

// raw pointer events, so listening starts the moment the finger touches and stops when it lifts
Widget _micButton(double height,BuildContext context,bool listening,VoidCallback onDown,VoidCallback onUp){
  return Listener(
    onPointerDown: (_) => onDown(),
    onPointerUp: (_) => onUp(),
    onPointerCancel: (_) => onUp(),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: height*0.15,width: height*0.15,
      decoration: BoxDecoration(
        color: listening ? const Color(0xFFC73E3E) : const Color(0xFF2E3790),
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: (listening ? const Color(0xFFC73E3E) : const Color(0xFF2E3790)).withValues(alpha: 0.35),blurRadius: listening ? 40 : 20,spreadRadius: listening ? 10 : 2)],
      ),
      child: Icon(Icons.mic_rounded,color: Colors.white,size: Responsive.icon(context, listening ? 56 : 48),),
    ),
  );
}

Widget _transcriptBox(BuildContext context,String transcript){
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr("What we heard"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
        const SizedBox(height: 6,),
        Text(transcript.isEmpty ? "..." : "\"$transcript\"",style: TextStyle(color: const Color(0xFF333333),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 14),height: 1.4),),
      ],
    ),
  );
}

Widget _typeBox(BuildContext context,TextEditingController controller,VoidCallback onDone){
  return TextField(
    controller: controller,
    minLines: 1,maxLines: 3,
    onSubmitted: (_) => onDone(),
    style: TextStyle(color: const Color(0xFF333333),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),
    decoration: InputDecoration(
      hintText: tr("Or type the note here"),
      hintStyle: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFFB0B4BA),fontSize: Responsive.font(context, 13)),
      filled: true,fillColor: Colors.white,isDense: true,
      suffixIcon: IconButton(onPressed: onDone,icon: const Icon(Icons.arrow_forward_rounded,color: Color(0xFF2E3790))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero,borderSide: const BorderSide(color: Color(0xFFE3E6F0))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero,borderSide: const BorderSide(color: Color(0xFF2E3790),width: 1.5)),
    ),
  );
}

Widget _aiChip(BuildContext context){
  return Row(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10,vertical: 5),
        decoration: BoxDecoration(color: const Color(0xFFECEFFD),borderRadius: BorderRadius.zero),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.offline_bolt_rounded,color: const Color(0xFF2E3790),size: Responsive.icon(context, 14),),
            const SizedBox(width: 4,),
            Text(tr("Read on this phone · works offline"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 11)),),
          ],
        ),
      ),
    ],
  );
}

Widget _readback(BuildContext context,CheckinDraft d,Map<String, bool?> current){
  return Container(
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
    child: Column(
      children: [
        for(ChecklistItem it in Checklists.items) _readbackRow(context, it, d.items[it.id], d.items[it.id] != null && d.items[it.id] != current[it.id]),
        if(d.nursesOnDuty != null) _extraRow(context, "Nurses on duty", "${d.nursesOnDuty}"),
        for(MapEntry<String, int> e in d.bloodUnits.entries) _extraRow(context, trf("Blood {0}", [e.key]), trf("{0} units", [e.value])),
      ],
    ),
  );
}

Widget _readbackRow(BuildContext context,ChecklistItem it,bool? v,bool changed){
  String label = v == null ? "Not said" : (v ? "Yes" : "No");
  Color c = v == null ? const Color(0xFFB0B4BA) : (v ? const Color(0xFF2E3790) : const Color(0xFFC73E3E));
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 8),
    decoration: BoxDecoration(color: changed ? const Color(0xFFECEFFD) : Colors.transparent,border: const Border(bottom: BorderSide(color: Color(0xFFFFFFFF)))),
    child: Row(
      children: [
        Expanded(child: Text(trCap(it.short),style: TextStyle(fontFamily: Fonts.nunito,color: v == null ? const Color(0xFF777777) : const Color(0xFF333333),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
        if(changed) Padding(padding: const EdgeInsets.only(right: 8),child: Text(tr("changed"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 10)),)),
        Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: c,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
      ],
    ),
  );
}

Widget _extraRow(BuildContext context,String label,String value){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 8),
    decoration: const BoxDecoration(color: Color(0xFFECEFFD),border: Border(bottom: BorderSide(color: Color(0xFFFFFFFF)))),
    child: Row(
      children: [
        Expanded(child: Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
        Text(tr(value),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
      ],
    ),
  );
}
