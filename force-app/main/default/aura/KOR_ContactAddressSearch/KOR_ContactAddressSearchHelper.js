({

    fnGetAddressInfo : function (component) {
        try {
            var recordId  = component.get("v.recordId");
            
            let fieldMap = {
                  'zipCode' : component.get("v.zipCodeApiName")
                , 'address'  : component.get("v.addressApiName")
                , 'detailAddress' : component.get("v.addressDetailApiName")
            };
            
            if(component.get("v.deliveryCodeApiName")) {
                fieldMap['deliveryCode'] = component.get("v.deliveryCodeApiName");
            }
            
            component.set("v.fieldMap", fieldMap);
            console.log('fieldMap : ', JSON.stringify(fieldMap));

            var action = component.get("c.getAddressInfo");
            action.setParams({recordId, 'fieldList' : Object.values(fieldMap)});

            action.setCallback(this, function(response) {
                try {
                    let addressInfo = {};
                    let returnValue = response.getReturnValue();
                    
                    Object.entries(fieldMap).forEach(field => {
                        let [key, value] = field;
                        addressInfo[key] = returnValue.addressInfo[value]; 
                    });
                    
                    console.log('fnGetAddressInfo addressInfo : ', JSON.stringify(addressInfo));
                    
                    component.set("v.fieldLabelMap", returnValue.mapFieldLabel); // 필드 라벨 맵
                    component.set("v.addressInfo", addressInfo);
                    component.set("v.isEditable", (addressInfo.zipCode && addressInfo.address)); // 수정 가능 여부 확인
                    component.set("v.isShowSpinner", false);

                    console.log('hey~');
                }
                catch (e) {
                    console.log('fnGetAddressInfo inner error : ', e.message);
                }
            });

            $A.enqueueAction(action);
        }
        catch (e) {
            console.log('fnGetAddressInfo error : ', e.message);
        }
    }, 

    fnHandlePostMessage : function (component, event) {
        window.addEventListener("message", $A.getCallback(function(event) {
            // 다음 주소 검색 API를 통해 선택된 주소 값인 경우에만 아래 로직 처리한다.
            if(event.data && event.data.userSelectedType) {
                // 사용자 선택 주소의 유형에 따라 저장 값을 분기처리 한다. (도로명/지번)
                switch (event.data.userSelectedType) {
                    case 'R' : // 선택 주소가 도로명일 경우, 주소 정보에 도로명 주소를 입력한다.
                        event.data.address = event.data.buildingName ? `${event.data.roadAddress} (${event.data.buildingName})` : event.data.roadAddress;
                        break;
                    case 'J' : // 선택 주소가 지번일 경우, 주소 정보에 지번 주소를 입력한다.
                        event.data.address = event.data.jibunAddress; // 
                        break;
                }
            }

            let searchResult = event.data;

            component.set("v.searchResult", searchResult);
            component.set("v.isAddressSearch", false);
            component.set("v.isAddressSelect", true);
            
            console.log(event.data);
        }), false);
    },

    
    fnUpdateHandle : function(component, isDelete) {
        console.log('fnUpdateHandle access');
        try {
            component.set("v.isShowSpinner", true);
            let recordId    = component.get("v.recordId");
            let fieldMap    = component.get("v.fieldMap");
            let addressData = component.get("v.isAddressSelect") ? component.get("v.searchResult") : component.get("v.addressInfo");
            let paramMap = {};

            Object.entries(fieldMap).forEach(field => {
                let [key, value] = field;

                let fieldApi = value;
                let fieldValue = (isDelete || !value) ? null : addressData[key];

                paramMap[key] = {fieldApi, fieldValue};
            });

            console.log('paramMap : ', JSON.stringify(paramMap));

            let param = {recordId, paramMap};

            this.fnAddressUpdate(component, param);
        }
        catch (e) {
            console.log('fnUpdateHandle error : ', e.message);
        }
        
    }, 

    fnAddressUpdate : function(component, param) {
        component.set("v.isShowSpinner", true);
        
        var action = component.get("c.updateAddress");
        
        console.log('fnAddressUpdate param : ', JSON.stringify(param));

        action.setParams(param);
        action.setCallback(this, function(response) {
            var state = response.getState();

            if (state === "SUCCESS") {
                component.set("v.isOpenEditing", false);
                component.set("v.isAddressSelect", false);
                component.set("v.isModalOpen", false);
                this.showToast('success', $A.get("$Label.c.KOR_UTIL_UpdatedSuccessfully"));
                this.fnGetAddressInfo(component); // 후원자 정보 재조회
            } 
        })
        $A.enqueueAction(action);
    },
    
    fnOpenConfirm: function(component, helper) {
        try {
            let confirmMsg   = $A.get("$Label.npsp.CMT_DeleteConfirm").replace('{0}',  $A.get("$Label.c.KOR_Address"));
            
            this.LightningConfirm.open({
                message : confirmMsg,
                theme   : 'info',
                label   :  `${$A.get("$Label.c.KOR_Address")} ${$A.get("$Label.npo02.Delete")}` 
            })
            .then(function(result) {

                if(result) {
                    let isDelete = true;
                    helper.fnUpdateHandle(component, isDelete);
                }
                else {
                    component.set("v.isShowSpinner", false);
                }
            });
            
        }
        catch (e) {
            console.log('fnOpenConfirm error : ', e.message);
        }
    },
    
    showToast : function(type, message) {
        var toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": type,
            "message": message,
            "type" : type
        });
        toastEvent.fire();
    }
})