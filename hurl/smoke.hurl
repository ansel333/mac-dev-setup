# 1. 登录并提取 Token
POST {{host}}/api/v1/auth/login
Content-Type: application/json
{
  "username": "{{test_user}}",
  "password": "{{test_pass}}"
}

HTTP 200
[Captures]
auth_token: jsonpath "$.data.token"
user_id: jsonpath "$.data.userId"
[Asserts]
jsonpath "$.code" == 0
header "Content-Type" contains "application/json"

# 2. 携带 Token 查询个人信息并断言
GET {{host}}/api/v1/users/{{user_id}}
Authorization: Bearer {{auth_token}}

HTTP 200
[Asserts]
status == 200
jsonpath "$.data.status" == "ACTIVE"
duration < 800
