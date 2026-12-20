import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Call/Data/CallRepo.dart';
import 'package:matri_kavach/Call/Domain/CallParty.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallBloc.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallEvents.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/ServiceLocator.dart';

// "Call" row: opens the list of everyone this phone can ring and starts the call
class CallButton extends StatelessWidget {
  final String party;
  final String? caseId;
  const CallButton({super.key,required this.party,this.caseId});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openList(context),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: const BoxDecoration(color: Colors.white,border: Border(top: BorderSide(color: Color(0xFFE3E6F0)),bottom: BorderSide(color: Color(0xFFE3E6F0)))),
        child: Row(
          children: [
            Icon(Icons.call_rounded,color: const Color(0xFF2E3790),size: Responsive.icon(context, 22),),
            const SizedBox(width: 12,),
            Expanded(child: Text(tr("Call over the internet"),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),)),
            Icon(Icons.chevron_right_rounded,color: const Color(0xFF9096AD),size: Responsive.icon(context, 22),),
          ],
        ),
      ),
    );
  }

  void _openList(BuildContext context){
    CallBloc callBloc = BlocProvider.of<CallBloc>(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.zero)),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr("Who do you want to call?"),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF1B1F4B),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 19)),),
                const SizedBox(height: 4,),
                Text(tr("Only people with the app open can be reached."),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontWeight: FontWeight.w500,fontSize: Responsive.font(context, 12)),),
                const SizedBox(height: 10,),
                FutureBuilder(
                  future: sl<CallRepo>().getParties(),
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Padding(padding: EdgeInsets.all(24),child: Center(child: CircularProgressIndicator(color: Color(0xFF2E3790))));
                    }
                    if (snap.data == null || snap.data!.statusCode != 200) {
                      return Padding(padding: const EdgeInsets.symmetric(vertical: 20),child: Text(tr("Could not load the list"),style: TextStyle(fontFamily: Fonts.urbanist,color: const Color(0xFF6B7080),fontSize: Responsive.font(context, 14)),));
                    }
                    List<CallParty> parties = (snap.data!.data as List<CallParty>).where((p) => p.key != party).toList();
                    return Column(
                      children: [
                        for(CallParty p in parties) _partyRow(context, p, () => _onCall(ctx, callBloc, p)),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onCall(BuildContext sheetContext,CallBloc callBloc,CallParty p){
    Navigator.pop(sheetContext);
    callBloc.add(StartCallEvent(to: p.key,caseId: caseId));
  }
}

Widget _partyRow(BuildContext context,CallParty p,VoidCallback onTap){
  return InkWell(
    onTap: p.online ? onTap : null,
    child: Container(
      height: 56,
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEDEFF5)))),
      child: Row(
        children: [
          Expanded(child: Text(tr(p.name),style: TextStyle(fontFamily: Fonts.urbanist,color: p.online ? const Color(0xFF1B1F4B) : const Color(0xFF9096AD),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 15)),)),
          Text(p.online ? tr("Online") : tr("Not open"),style: TextStyle(fontFamily: Fonts.urbanist,color: p.online ? const Color(0xFF15803D) : const Color(0xFF9096AD),fontWeight: FontWeight.w600,fontSize: Responsive.font(context, 12)),),
        ],
      ),
    ),
  );
}
