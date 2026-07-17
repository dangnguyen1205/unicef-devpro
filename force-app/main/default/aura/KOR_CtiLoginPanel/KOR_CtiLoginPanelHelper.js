/*
Copyright 2016 salesforce.com, inc. All rights reserved.

Use of this software is subject to the salesforce.com Developerforce Terms of Use and other applicable terms that salesforce.com may make available, as may be amended from time to time. You may not decompile, reverse engineer, disassemble, attempt to derive the source code of, decrypt, modify, or create derivative works of this software, updates thereto, or any part thereof. You may not use the software to engage in any development activity that infringes the rights of a third party, including that which interferes with, damages, or accesses in an unauthorized manner the servers, networks, or other properties or services of salesforce.com or any third party.

WITHOUT LIMITING THE GENERALITY OF THE FOREGOING, THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED. IN NO EVENT SHALL SALESFORCE.COM HAVE ANY LIABILITY FOR ANY DAMAGES, INCLUDING BUT NOT LIMITED TO, DIRECT, INDIRECT, SPECIAL, INCIDENTAL, PUNITIVE, OR CONSEQUENTIAL DAMAGES, OR DAMAGES BASED ON LOST PROFITS, DATA OR USE, IN CONNECTION WITH THE SOFTWARE, HOWEVER CAUSED AND, WHETHER IN CONTRACT, TORT OR UNDER ANY OTHER THEORY OF LIABILITY, WHETHER OR NOT YOU HAVE BEEN ADVISED OF THE POSSIBILITY OF SUCH DAMAGES.
*/

({
    // enable click to dial, and bring up the phone panel.
    handleLogin : function(cmp) {

        var cmpCtiId = cmp.find("ctiId");
        var cmpPhoneNo = cmp.find("phoneNo");

        var ctiId = cmpCtiId.get("v.value");
        var phoneNo = cmpPhoneNo.get("v.value");

        if(ctiId == undefined || ctiId == ""){
            cmp.getEvent('renderPanel').setParams({
                toast : {type : 'warning', message : '상담사 ID를 입력하시기 바랍니다.'}
            }).fire();
            cmpCtiId.focus();
            return;
        }

        if(phoneNo == undefined || phoneNo == ""){
            cmp.getEvent('renderPanel').setParams({
                toast : {type : 'warning', message : '내선번호를 입력하시기 바랍니다.'}
            }).fire();
            cmpPhoneNo.focus();
            return;
        }

        cmp.getEvent('renderPanel').setParams({
            attributes : {spinnerYn : true}
        }).fire();
        
        var action = cmp.get("c.checkLoginInfo");
        action.setParams({
            "ctiId" : ctiId,
            "ctiPhone" : phoneNo
        });
        action.setCallback(this, function(response){
            var state = response.getState();
            if (state === "SUCCESS") {
                var result = response.getReturnValue();
                if (result) {
                    //CTI 로그인 이벤트 발생
                    var lightningAppExternalEvent = $A.get("e.c:KOR_SoftphoneToVfEvent");
                    lightningAppExternalEvent.setParams({
                        'data':{
                            'type' : 'LOGIN',
                            'ctiLoginID' : ctiId,
                            'phoneNo' : phoneNo
                        }
                    });
                    lightningAppExternalEvent.fire();
                } else {
                    cmp.getEvent('renderPanel').setParams({
                        toast : {type : 'error', message : '입력하신 로그인 정보가 사용자 정보와 일치하지 않습니다.'}
                    }).fire();
                }
            } else {
                cmp.getEvent('renderPanel').setParams({
                	toast : {type : 'error', message : '입력하신 로그인 정보가 사용자 정보와 일치하지 않습니다.'}
                }).fire();
            }
            //spinner 호출
            cmp.getEvent('renderPanel').setParams({
                attributes : {spinnerYn : false}
            }).fire(); 
        });
        $A.enqueueAction(action);
        
    }

})