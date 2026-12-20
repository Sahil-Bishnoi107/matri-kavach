import 'package:matri_kavach/District/Domain/Checkin.dart';

class DistrictEvents {}

class LoadDistrictEvent extends DistrictEvents{}

class RefreshDistrictEvent extends DistrictEvents{}

class SaveCheckinEvent extends DistrictEvents{
  Checkin checkin;
  SaveCheckinEvent({required this.checkin});
}

class SetFullEvent extends DistrictEvents{
  String facilityId;
  bool isFull;
  SetFullEvent({required this.facilityId,required this.isFull});
}
