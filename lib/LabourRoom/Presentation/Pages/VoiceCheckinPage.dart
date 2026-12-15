import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/LabourRoom/Domain/CheckinExtractor.dart';
import 'package:matri_kavach/LabourRoom/Domain/VoiceResult.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';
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
  String locale = "hi_IN";
  String transcript = "";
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
      backgroundColor: const Color(0xFFF5F7FA),
      body: PageFrame(
        title: "Voice check-in",
        subtitle: "Speak the shift note, then check the list",
        bottom: draft == null ? null : Column(
          children: [
            BigButton(label: "Confirm",color: const Color(0xFF15803D),icon: Icons.check_circle_rounded,onTap: _onConfirm,),
            const SizedBox(height: 8,),
            Row(
              children: [
                Expanded(child: BigButton(label: "Edit",color: const Color(0xFF333333),outlined: true,onTap: _onEdit,)),
                const SizedBox(width: 10,),
                Expanded(child: BigButton(label: "Re-record",color: const Color(0xFF15803D),outlined: true,onTap: _onRerecord,)),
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
                    if(draft == null) SizedBox(height: height*0.03,),
                    if(draft == null) Center(child: _micButton(height, context, listening, _onMic)),
                    if(draft == null) SizedBox(height: height*0.015,),
                    if(draft == null) Center(child: Text(listening ? "Listening... speak for up to 30 seconds" : (sttReady ? "Tap the mic and speak the shift note" : "Speech not available here: type the note below"),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF777777),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
                    if(error != null) Padding(padding: const EdgeInsets.only(top: 6),child: Text(error!,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF15803D),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),)),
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
      if(!mounted){return;}
      setState(() { sttReady = ok; });
    }
    catch(e){
      print("Exception occured while starting speech : $e");
    }
  }

  void _onSpeechError(dynamic e){
    if(!mounted){return;}
    setState(() {
      listening = false;
      error = "Could not hear clearly. Try again or type the note.";
    });
  }

  void _onSpeechStatus(String status){
    if(!mounted){return;}
    if(status == "done" || status == "notListening"){
      bool wasListening = listening;
      setState(() { listening = false; });
      if(wasListening && transcript.trim().isNotEmpty && draft == null){_extract(transcript);}
    }
  }

  void _onLocale(String l){
    setState(() { locale = l; });
  }

  Future<void> _onMic()async{
    if(!sttReady){return;}
    if(listening){
      await stt.stop();
      return;
    }
    setState(() {
      transcript = "";
      error = null;
      listening = true;
    });
    await stt.listen(
      onResult: _onSpeechResult,
      listenOptions: SpeechListenOptions(partialResults: true,onDevice: true,listenMode: ListenMode.dictation,localeId: locale,listenFor: const Duration(seconds: 30),pauseFor: const Duration(seconds: 4)),
    );
  }

  void _onSpeechResult(SpeechRecognitionResult r){
    setState(() { transcript = r.recognizedWords; });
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
      typedController.clear();
    });
  }
}

Widget _languageRow(BuildContext context,String locale,void Function(String) onLocale){
  return Row(
    children: [
      Text("Language",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF777777),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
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
    borderRadius: BorderRadius.circular(8),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 7),
      decoration: BoxDecoration(color: selected ? const Color(0xFF15803D) : Colors.white,borderRadius: BorderRadius.circular(8),border: Border.all(color: selected ? const Color(0xFF15803D) : const Color(0xFFF0F1F4))),
      child: Text(label,style: TextStyle(color: selected ? Colors.white : const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
    ),
  );
}

Widget _micButton(double height,BuildContext context,bool listening,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    customBorder: const CircleBorder(),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: height*0.15,width: height*0.15,
      decoration: BoxDecoration(
        color: listening ? const Color(0xFF15803D) : const Color(0xFF15803D),
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: (listening ? const Color(0xFF15803D) : const Color(0xFF15803D)).withValues(alpha: 0.35),blurRadius: listening ? 40 : 20,spreadRadius: listening ? 10 : 2)],
      ),
      child: Icon(listening ? Icons.stop_rounded : Icons.mic_rounded,color: Colors.white,size: Responsive.icon(context, 48),),
    ),
  );
}

Widget _transcriptBox(BuildContext context,String transcript){
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("What we heard",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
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
      hintText: "Or type the note here",
      hintStyle: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFFB0B4BA),fontSize: Responsive.font(context, 13)),
      filled: true,fillColor: Colors.white,isDense: true,
      suffixIcon: IconButton(onPressed: onDone,icon: const Icon(Icons.arrow_forward_rounded,color: Color(0xFF15803D))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8),borderSide: const BorderSide(color: Color(0xFFF0F1F4))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8),borderSide: const BorderSide(color: Color(0xFF15803D),width: 1.5)),
    ),
  );
}

Widget _aiChip(BuildContext context){
  return Row(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10,vertical: 5),
        decoration: BoxDecoration(color: const Color(0xFFE8F5EC),borderRadius: BorderRadius.circular(8)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.offline_bolt_rounded,color: const Color(0xFF15803D),size: Responsive.icon(context, 14),),
            const SizedBox(width: 4,),
            Text("Read on this phone · works offline",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF15803D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 11)),),
          ],
        ),
      ),
    ],
  );
}

Widget _readback(BuildContext context,CheckinDraft d,Map<String, bool?> current){
  return Container(
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(10)),
    child: Column(
      children: [
        for(ChecklistItem it in Checklists.items) _readbackRow(context, it, d.items[it.id], d.items[it.id] != null && d.items[it.id] != current[it.id]),
        if(d.nursesOnDuty != null) _extraRow(context, "Nurses on duty", "${d.nursesOnDuty}"),
        for(MapEntry<String, int> e in d.bloodUnits.entries) _extraRow(context, "Blood ${e.key}", "${e.value} units"),
      ],
    ),
  );
}

Widget _readbackRow(BuildContext context,ChecklistItem it,bool? v,bool changed){
  String label = v == null ? "Not said" : (v ? "Yes" : "No");
  Color c = v == null ? const Color(0xFFB0B4BA) : (v ? const Color(0xFF15803D) : const Color(0xFFDC2626));
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 8),
    decoration: BoxDecoration(color: changed ? const Color(0xFFE8F5EC) : Colors.transparent,border: const Border(bottom: BorderSide(color: Color(0xFFF5F7FA)))),
    child: Row(
      children: [
        Expanded(child: Text(it.short[0].toUpperCase() + it.short.substring(1),style: TextStyle(fontFamily: Fonts.urbanist,color: v == null ? const Color(0xFF777777) : const Color(0xFF333333),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
        if(changed) Padding(padding: const EdgeInsets.only(right: 8),child: Text("changed",style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF14532D),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 10)),)),
        Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: c,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
      ],
    ),
  );
}

Widget _extraRow(BuildContext context,String label,String value){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 8),
    decoration: const BoxDecoration(color: Color(0xFFE8F5EC),border: Border(bottom: BorderSide(color: Color(0xFFF5F7FA)))),
    child: Row(
      children: [
        Expanded(child: Text(label,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF333333),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13)),)),
        Text(value,style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 13)),),
      ],
    ),
  );
}
