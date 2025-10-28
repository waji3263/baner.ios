import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:whoxachat/Models/get_contact_model.dart';
import 'package:whoxachat/Models/my_contacts_model.dart';
import 'package:whoxachat/src/global/api_helper.dart';
import 'package:http/http.dart' as http;
import 'package:whoxachat/src/global/strings.dart';

final ApiHelper apiHelper = ApiHelper();

class GetAllDeviceContact extends GetxController {
  RxBool isGetContectLoading = false.obs;
  RxBool isGetMYContectLoading = false.obs;

  RxInt getMyContact = 1.obs;

  Rx<MyContactModel> myContactsData = MyContactModel().obs;

  @override
  void onInit() {
    getAllContactApi();
    super.onInit();
  }

  Rx<GetContactModel?> model = GetContactModel().obs;
  RxList<NewContactList> getList = <NewContactList>[].obs;
  Future<void> getAllContactApi({var contact}) async {
    isGetContectLoading.value = true;
    var uri = Uri.parse(apiHelper.getAllContact);
    var request = http.MultipartRequest("POST", uri);
    Map<String, String> headers = {
      'Authorization': 'Bearer ${Hive.box(userdata).get(authToken)}',
      "Accept": "application/json",
    };
    log("AAAAAA get all contact: $contact");
    request.headers.addAll(headers);

    // Fix: Send proper JSON array instead of empty string
    if (contact == null || contact == '') {
      request.fields['contact_list'] = '[]'; // Send empty JSON array
    } else {
      request.fields['contact_list'] = contact;
    }
    log("FEILDs:${request.fields}");
    var response = await request.send();
    String responseData = await response.stream.transform(utf8.decoder).join();
    var userData = json.decode(responseData);

    model.value = GetContactModel.fromJson(userData);

    if (response.statusCode == 200) {
      getList.clear();
      if (model.value != null) {
        for (int i = 0; i < model.value!.newContactList!.length; i++) {
          getList.add(model.value!.newContactList![i]);
        }
      }
      isGetContectLoading.value = false;
      log("API_CONTACT_RESPONSE: $userData");
    } else if (response.statusCode == 500) {
      isGetContectLoading.value = false;
      log("API_CONTACT_RESPONSE: $userData");
    }
    isGetContectLoading.value = false;
  }

  myContact({
    bool isAddData = false,
  }) async {
    try {
      isGetMYContectLoading.value = isAddData == false ? false : true;
      if (isAddData == true) {
        getMyContact.value = getMyContact.value + 1;
      } else {
        getMyContact.value = 1;
      }
      final responseJson = await apiHelper.postMethod(
        url: apiHelper.myContacts,
        headers: {
          'Authorization': 'Bearer ${Hive.box(userdata).get(authToken)}',
          'Content-Type': 'application/json',
        },
        requestBody: {
          "page": getMyContact.value,
        },
      );

      if (responseJson["success"] == true) {
        log("$responseJson", name: "myContactsData");
        myContactsData.value = MyContactModel.fromJson(responseJson);
        debugPrint(
            "myContactsData length ${myContactsData.value.myContactList!.length}");
        if (getMyContact.value == myContactsData.value.pagination!.totalPages) {
          myContactsData.refresh();
        } else {
          if (getMyContact.value != 1) {
            myContact(isAddData: true);
          }
        }
      }

      isGetMYContectLoading.value = false;
    } catch (e) {
      isGetMYContectLoading.value = false;

      debugPrint('get my contacts failed : $e');
    }
  }
}

// controllers/get_all_device_contact.dart
// import 'dart:convert';
// import 'dart:developer';

// import 'package:get/get.dart';
// import 'package:hive/hive.dart';
// import 'package:http/http.dart' as http;

// // These two models define distinct list‐item types:
// import 'package:whoxachat/Models/get_contact_model.dart'
//     show GetContactModel, NewContactList;
// import 'package:whoxachat/Models/my_contacts_model.dart'
//     show MyContactModel, MyContactList;

// import 'package:whoxachat/src/global/api_helper.dart';
// import 'package:whoxachat/src/global/strings.dart';

// final ApiHelper apiHelper = ApiHelper();

// class GetAllDeviceContact extends GetxController {
//   // ─── Loading flags ─────────────────────────────────────────
//   final RxBool isGetContactLoading = false.obs;
//   final RxBool isLoadingMyContacts = false.obs;

//   // ─── Pagination state ──────────────────────────────────────
//   final RxInt currentPage = 1.obs;
//   final RxInt totalPages = 1.obs;

//   // ─── Data storage ─────────────────────────────────────────
//   /// Accumulated pages of “who uses our app” contacts
//   final RxList<MyContactList> allPagesContacts = <MyContactList>[].obs;

//   /// Raw paging model (you can still read pagination info here)
//   final Rx<MyContactModel> myContactsData = MyContactModel().obs;

//   /// Sync‐to‐server model for device contacts
//   final Rx<GetContactModel?> model = GetContactModel().obs;
//   final RxList<NewContactList> getList = <NewContactList>[].obs;

//   // ─── Lifecycle ────────────────────────────────────────────
//   @override
//   void onInit() {
//     super.onInit();
//     // load page 1 of “my contacts”
//     fetchMyContacts(reset: true);
//   }

//   // ─── 1) Sync device contacts → server → getList ──────────
//   Future<void> getAllContactApi({String? contact}) async {
//     isGetContactLoading.value = true;
//     try {
//       final uri = Uri.parse(apiHelper.getAllContact);
//       final resp = await http.post(
//         uri,
//         headers: {
//           'Authorization': 'Bearer ${Hive.box(userdata).get(authToken)}',
//           'Content-Type': 'application/json',
//           'Accept': 'application/json',
//         },
//         body: jsonEncode({'contact_list': contact ?? ''}),
//       );

//       if (resp.statusCode != 200) {
//         throw Exception('HTTP ${resp.statusCode}');
//       }

//       final data = json.decode(resp.body);
//       model.value = GetContactModel.fromJson(data);

//       // Replace old entries
//       getList
//         ..clear()
//         ..addAll(model.value?.newContactList ?? []);

//       log('getAllContactApi success: $data');
//     } catch (e) {
//       log('getAllContactApi failed: $e');
//       rethrow;
//     } finally {
//       isGetContactLoading.value = false;
//     }
//   }

//   // ─── 2) Paginated fetch of “who uses our app” ────────────
//   ///
//   /// Set `reset: true` to start from page 1 (clearing old data),
//   /// or `reset: false` to fetch the next page.
//   Future<void> fetchMyContacts({bool reset = false}) async {
//     if (reset) {
//       currentPage.value = 1;
//       allPagesContacts.clear();
//     } else {
//       if (currentPage.value >= totalPages.value) return;
//       currentPage.value++;
//     }

//     isLoadingMyContacts.value = true;
//     try {
//       final responseJson = await apiHelper.postMethod(
//         url: apiHelper.myContacts,
//         headers: {
//           'Authorization': 'Bearer ${Hive.box(userdata).get(authToken)}',
//           'Content-Type': 'application/json',
//         },
//         requestBody: {'page': currentPage.value},
//       );

//       if (responseJson['success'] != true) {
//         throw Exception('Server error: ${responseJson['message']}');
//       }

//       // Parse the page
//       final fetched = MyContactModel.fromJson(responseJson);
//       // Update pagination
//       totalPages.value = fetched.pagination?.totalPages ?? 1;

//       // Merge this page’s items
//       final List<MyContactList> pageList = fetched.myContactList ?? [];
//       allPagesContacts.addAll(pageList);

//       // Update the exposed model and override its list
//       myContactsData.value = fetched;
//       myContactsData.value.myContactList = allPagesContacts;
//       myContactsData.refresh();

//       log('fetchMyContacts page ${currentPage.value}/${totalPages.value}: loaded ${pageList.length}');
//     } catch (e) {
//       log('fetchMyContacts failed on page ${currentPage.value}: $e');
//       rethrow;
//     } finally {
//       isLoadingMyContacts.value = false;
//     }
//   }
// }
