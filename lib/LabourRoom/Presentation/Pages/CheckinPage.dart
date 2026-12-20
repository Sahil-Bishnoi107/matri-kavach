import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Common/Widgets/BigButton.dart';
import 'package:matri_kavach/Common/Widgets/PageFrame.dart';
import 'package:matri_kavach/District/Domain/Checkin.dart';
import 'package:matri_kavach/District/Domain/Facility.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictEvents.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/LabourRoom/Domain/VoiceResult.dart';
import 'package:matri_kavach/LabourRoom/Presentation/Pages/VoiceCheckinPage.dart';
import 'package:matri_kavach/Referral/Domain/Checklists.dart';

class CheckinPage extends StatefulWidget {
  final String facilityId;
  const CheckinPage({super.key,required this.facilityId});

  @override
  State<CheckinPage> createState() => _CheckinPageState();
}

class _CheckinPageState extends State<CheckinPage> {
  Map<String, bool?> items = {};
  int nurses = 0;
  Map<String, int> units = {};
  Set<String> changed = {};
  String source = "tap";
  bool saving = false;
  late Facility facility;

  @override
  void initState() {
    super.initState();
    DistrictStates st = BlocProvider.of<DistrictBloc>(context).state;
    for(ChecklistItem it in Checklists.items){
      items[it.id] = null;
    }
    if(st is LoadedDistrictState){
      facility = st.district.facility(widget.facilityId);
      Checkin? last = st.district.checkins[widget.facilityId];
      if(last != null){
        items = Map<String, bool?>.from(last.items);
        nurses = last.nursesOnDuty;
        units = Map<String, int>.from(last.bloodUnits);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    double height = MediaQuery.of(context).size.height;
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: BlocListener<DistrictBloc, DistrictStates>(
        listener: _onDistrictState,
        child: PageFrame(
        title: "Shift check-in",
        subtitle: facility.name,
        bottom: BigButton(label: saving ? "Saving..." : "Confirm check-in",color: const Color(0xFF2E3790),icon: Icons.check_circle_rounded,onTap: saving ? null : _onConfirm,),
        child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: width*0.04),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: height*0.022,),
                    _micCard(height, width, context, _onMic),
                    SizedBox(height: height*0.02,),
                    for(String g in Checklists.groups) _group(context, g, items, changed, _onItem),
                    _nursesRow(context, nurses, _onNurses),
                    SizedBox(height: height*0.015,),
                    _bloodGrid(context, units, _onUnits),
                    SizedBox(height: height*0.015,),
                    Text(tr(Checklists.signedBy),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF777777),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 11)),),
                    SizedBox(height: height*0.02,),
                  ],
                ),
              ),
        ),
      ),
    );
  }

  void _onItem(String id,bool value){
    setState(() {
      items[id] = items[id] == value ? null : value;
      changed.remove(id);
    });
  }

  void _onNurses(int delta){
    setState(() { nurses = (nurses + delta).clamp(0, 99); });
  }

  void _onUnits(String group,int delta){
    setState(() {
      int v = ((units[group] ?? 0) + delta).clamp(0, 99);
      units[group] = v;
    });
  }

  Future<void> _onMic()async{
    VoiceResult? res = await Navigator.push(context, MaterialPageRoute(builder: (_) => VoiceCheckinPage(current: Map<String, bool?>.from(items))));
    if(res == null || !mounted){return;}
    Set<String> ch = {};
    // a spoken "not known" clears the old answer too, so last shift's yes is not carried over
    res.draft.items.forEach((id, v){
      if(v != null || res.draft.unknown.contains(id)){
        if(items[id] != v){ch.add(id);}
        items[id] = v;
      }
    });
    if(res.draft.nursesOnDuty != null){nurses = res.draft.nursesOnDuty!;}
    res.draft.bloodUnits.forEach((g, n){ units[g] = n; });
    setState(() {
      changed = ch;
      source = "voice";
    });
    if(res.confirmed){_onConfirm();}
  }

  // a zero is kept: "0 units of B+" is an answer, not a missing one
  void _onConfirm(){
    Map<String, int> cleanUnits = Map<String, int>.from(units);
    Checkin c = Checkin(facilityId: widget.facilityId,items: Map<String, bool?>.from(items),nursesOnDuty: nurses,bloodUnits: cleanUnits,time: DateTime.now(),by: facility.inCharge,source: source);
    setState(() {saving = true;});
    BlocProvider.of<DistrictBloc>(context).add(SaveCheckinEvent(checkin: c));
  }

  // "saved" only once the server has it
  void _onDistrictState(BuildContext context,DistrictStates state){
    if(!saving){return;}
    if(state is SaveFailedDistrictState){
      setState(() {saving = false;});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr("Could not save the check-in. Check the internet and try again."))));
      return;
    }
    if(state is! SavedCheckinDistrictState){return;}
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(nurses < 2 ? tr("Check-in saved. Fewer than 2 nurses: tell the district officer.") : tr("Check-in saved. Unanswered items count as No."))));
    Navigator.pop(context);
  }
}

Widget _micCard(double height,double width,BuildContext context,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.zero,
    child: Container(
      height: 104,
      decoration: BoxDecoration(
        color: const Color(0xFF2E3790),
        borderRadius: BorderRadius.zero,
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  height: 56,width: 56,
                  decoration: const BoxDecoration(color: Colors.white,shape: BoxShape.circle),
                  child: Icon(Icons.mic_rounded,color: const Color(0xFF2E3790),size: Responsive.icon(context, 28),),
                ),
                SizedBox(width: width*0.04,),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr("Speak the shift note"),style: TextStyle(fontFamily: Fonts.outfit,color: Colors.white,fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 20)),),
                      const SizedBox(height: 2,),
                      Text(tr("Hindi, English or mixed"),style: TextStyle(fontFamily: Fonts.nunito,color: Colors.white.withValues(alpha: 0.9),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 13)),),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _group(BuildContext context,String group,Map<String, bool?> items,Set<String> changed,void Function(String,bool) onItem){
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr(group),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),),
        const SizedBox(height: 8,),
        Container(
          decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
          child: Column(
            children: [
              for(ChecklistItem it in Checklists.items.where((i) => i.group == group)) _itemRow(context, it, items[it.id], changed.contains(it.id), onItem),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _itemRow(BuildContext context,ChecklistItem it,bool? value,bool isChanged,void Function(String,bool) onItem){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 9),
    decoration: BoxDecoration(
      color: isChanged ? const Color(0xFFECEFFD) : Colors.transparent,
      border: const Border(bottom: BorderSide(color: Color(0xFFFFFFFF))),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(it.label),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 13),height: 1.3),),
              if(value == null) Text(tr("Not answered · counts as No"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 10)),),
              if(isChanged) Text(tr("Changed by voice"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 10)),),
            ],
          ),
        ),
        const SizedBox(width: 8,),
        _toggle(context, "Yes", value == true, const Color(0xFF2E3790), () => onItem(it.id, true)),
        const SizedBox(width: 6,),
        _toggle(context, "No", value == false, const Color(0xFFC73E3E), () => onItem(it.id, false)),
      ],
    ),
  );
}

Widget _toggle(BuildContext context,String label,bool selected,Color color,VoidCallback onTap){
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.zero,
    child: Container(
      height: 36,width: 50,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? color : Colors.white,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: selected ? color : const Color(0xFFD7D7D7)),
      ),
      child: Text(tr(label),style: TextStyle(fontFamily: Fonts.nunito,color: selected ? Colors.white : const Color(0xFF777777),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
    ),
  );
}

Widget _nursesRow(BuildContext context,int nurses,void Function(int) onNurses){
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14,vertical: 10),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr("Nurses on duty"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
              if(nurses < 2) Text(tr("Fewer than 2 alerts the district"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 11)),),
            ],
          ),
        ),
        _stepper(context, nurses, () => onNurses(-1), () => onNurses(1)),
      ],
    ),
  );
}

Widget _bloodGrid(BuildContext context,Map<String, int> units,void Function(String,int) onUnits){
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr("Blood units per group"),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),),
        const SizedBox(height: 10,),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,crossAxisSpacing: 8,
          childAspectRatio: 3.2,
          children: [
            for(String g in Checklists.bloodGroups) Container(
              padding: const EdgeInsets.only(left: 10),
              decoration: BoxDecoration(color: const Color(0xFFFFFFFF),borderRadius: BorderRadius.zero),
              child: Row(
                children: [
                  Expanded(child: Text(tr(g),style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF2E3790),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),)),
                  _stepper(context, units[g] ?? 0, () => onUnits(g, -1), () => onUnits(g, 1)),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _stepper(BuildContext context,int value,VoidCallback onMinus,VoidCallback onPlus){
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      InkWell(onTap: onMinus,child: Container(height: 30,width: 30,decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFD7D7D7))),child: const Icon(Icons.remove_rounded,size: 16,color: Color(0xFF333333)),)),
      SizedBox(width: 30,child: Text("$value",textAlign: TextAlign.center,style: TextStyle(fontFamily: Fonts.nunito,color: const Color(0xFF333333),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 14)),)),
      InkWell(onTap: onPlus,child: Container(height: 30,width: 30,decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.zero,border: Border.all(color: const Color(0xFFD7D7D7))),child: const Icon(Icons.add_rounded,size: 16,color: Color(0xFF333333)),)),
    ],
  );
}
