#!/bin/bash
# 合并后的构建脚本，支持APK和XAPK格式
BUILD_TOOLS_DIR=$(find ${ANDROID_HOME}/build-tools -maxdepth 1 -type d | sort -V | tail -n 1)
AAPT_PATH="${BUILD_TOOLS_DIR}/aapt"
DOWNLOAD_DIR="."
GAME_SERVER=$1
APK_URL=$2
BUILD_TYPE="APK"
SERVER_UC=$(printf '%s' "${GAME_SERVER}" | tr 'a-z' 'A-Z')
DOWNLOAD_MODE="url"

CHECK_PARAM() {
    if [ -z "${GAME_SERVER}" ]; then echo "服务器名称不能为空"; exit 1; fi
    if ! echo "${GAME_SERVER}" | grep -q "^[a-zA-Z0-9]*$"; then echo "服务器参数包含非英文数字字符"; exit 1; fi
    case "${SERVER_UC}" in
        "TW" | "EN" | "JP" | "KR") BUILD_TYPE="XAPK"; DOWNLOAD_MODE="xapk"; echo "检测到需要使用XAPK构建模式: ${GAME_SERVER}" ;;
        "HUAWEI") BUILD_TYPE="APK"; DOWNLOAD_MODE="huawei"; echo "使用华为应用市场直取模式" ;;
        "MEIZU") BUILD_TYPE="APK"; DOWNLOAD_MODE="meizu"; echo "使用魅族应用商店直取模式" ;;
        *) DOWNLOAD_MODE="url"; if [ -z "${APK_URL}" ]; then echo "APK下载链接不能为空"; exit 1; fi; BUILD_TYPE="APK"; echo "使用标准APK构建模式" ;;
    esac
}

SET_BUNDLE_ID() {
    case "${SERVER_UC}" in
        "TW") GAME_BUNDLE_ID="com.hkmanjuu.azurlane.gp" ;;
        "EN") GAME_BUNDLE_ID="com.YoStarEN.AzurLane" ;;
        "JP") GAME_BUNDLE_ID="com.YoStarJP.AzurLane" ;;
        "KR") GAME_BUNDLE_ID="kr.txwy.and.blhx" ;;
    esac
    APK_FILENAME="${GAME_BUNDLE_ID}.apk"
    echo "已设置包名为: ${GAME_BUNDLE_ID}"
}

DOWNLOAD_APKEEP() {
    local OWNER="EFForg" REPO="apkeep" LIB_PLATFORM="x86_64-unknown-linux-gnu" FILENAME="apkeep"
    echo "正在下载apkeep工具..."
    local API_RESPONSE=$(curl -s "https://api.github.com/repos/${OWNER}/${REPO}/releases/tags/1.0.0")
    local DOWNLOAD_LINK=$(echo "${API_RESPONSE}" | jq -r ".assets[] | select(.name | contains(\"${LIB_PLATFORM}\")) | .browser_download_url" | head -n 1)
    if [ -z "${DOWNLOAD_LINK}" ] || [ "${DOWNLOAD_LINK}" == "null" ]; then echo "无法找到Apkeep下载链接"; exit 1; fi
    curl -L -o "${DOWNLOAD_DIR}/${FILENAME}" "${DOWNLOAD_LINK}"
    if [ $? -eq 0 ]; then echo "Apkeep下载成功！"; chmod +x "${DOWNLOAD_DIR}/${FILENAME}"; else echo "Apkeep下载失败"; exit 1; fi
}

DOWNLOAD_APKTOOL() {
    local OWNER="iBotPeaches" REPO="Apktool" FILENAME="apktool.jar" DOWNLOAD_LINK="" FIXED_TAG=""
    echo "正在下载Apktool..."
    if [ "${SERVER_UC}" == "TW" ]; then FIXED_TAG="v2.12.1"; fi
    if [ -n "${FIXED_TAG}" ]; then
        DOWNLOAD_LINK="https://github.com/${OWNER}/${REPO}/releases/download/${FIXED_TAG}/apktool_${FIXED_TAG#v}.jar"
    else
        local API_RESPONSE=""
        if [ -n "${GITHUB_TOKEN}" ]; then
            API_RESPONSE=$(curl -s -H "Authorization: Bearer ${GITHUB_TOKEN}" "https://api.github.com/repos/${OWNER}/${REPO}/releases/latest")
        else
            API_RESPONSE=$(curl -s "https://api.github.com/repos/${OWNER}/${REPO}/releases/latest")
        fi
        DOWNLOAD_LINK=$(printf '%s' "${API_RESPONSE}" | jq -r '[.assets[]? | select(.name | endswith(".jar")) | .browser_download_url] | first // empty' 2>/dev/null)
        if [ -z "${DOWNLOAD_LINK}" ] || [ "${DOWNLOAD_LINK}" = "null" ]; then
            local LATEST_TAG
            LATEST_TAG=$(curl -sI "https://github.com/${OWNER}/${REPO}/releases/latest" | tr -d '\r' | awk -F'/tag/' 'tolower($1) ~ /^location:/ {print $2; exit}')
            if [ -n "${LATEST_TAG}" ]; then DOWNLOAD_LINK="https://github.com/${OWNER}/${REPO}/releases/download/${LATEST_TAG}/apktool_${LATEST_TAG#v}.jar"; fi
        fi
    fi
    if [ -z "${DOWNLOAD_LINK}" ] || [ "${DOWNLOAD_LINK}" = "null" ]; then echo "无法找到Apktool下载链接"; exit 1; fi
    echo "Apktool下载地址：${DOWNLOAD_LINK}"
    if curl -fsSL -o "${DOWNLOAD_DIR}/${FILENAME}" "${DOWNLOAD_LINK}"; then echo "Apktool下载成功！"; else echo "Apktool下载失败"; exit 1; fi
}

DOWNLOAD_APK() {
    if [ "${DOWNLOAD_MODE}" = "huawei" ]; then
        local HUAWEI_ID="com.bilibili.blhx.huawei"
        echo "正在通过 apkeep 从华为应用市场下载 ${HUAWEI_ID}..."
        "${DOWNLOAD_DIR}/apkeep" -a "${HUAWEI_ID}" -d huawei-app-gallery "${DOWNLOAD_DIR}/"
        if [ $? -ne 0 ]; then echo "华为渠道包下载失败！"; exit 1; fi
        local SRC_APK=$(find "${DOWNLOAD_DIR}" -maxdepth 1 -name "${HUAWEI_ID}*.apk" | head -n 1)
        if [ -z "${SRC_APK}" ]; then
            local SRC_XAPK=$(find "${DOWNLOAD_DIR}" -maxdepth 1 -name "${HUAWEI_ID}*.xapk" | head -n 1)
            if [ -n "${SRC_XAPK}" ]; then
                echo "下载到的是 XAPK，试着提取其中的 APK..."
                mkdir -p "${DOWNLOAD_DIR}/${HUAWEI_ID}_unzip"
                unzip -o "${SRC_XAPK}" -d "${DOWNLOAD_DIR}/${HUAWEI_ID}_unzip" > /dev/null
                local BEST="" BEST_SIZE=0 SZ=0
                for f in "${DOWNLOAD_DIR}/${HUAWEI_ID}_unzip"/*.apk; do
                    [ -f "$f" ] || continue
                    SZ=$(stat -c%s "$f" 2>/dev/null || stat -f%z "$f")
                    if [ "$SZ" -gt "$BEST_SIZE" ]; then BEST="$f"; BEST_SIZE=$SZ; fi
                done
                SRC_APK="$BEST"
            fi
        fi
        if [ -z "${SRC_APK}" ] || [ ! -f "${SRC_APK}" ]; then echo "未找到华为渠道包"; ls -la "${DOWNLOAD_DIR}"; exit 1; fi
        mv -f "${SRC_APK}" "${DOWNLOAD_DIR}/${GAME_SERVER}.apk"
        echo "华为渠道包 [${GAME_SERVER}.apk] 下载完成"
    elif [ "${DOWNLOAD_MODE}" = "meizu" ]; then
        local MEIZU_ID="com.bilibili.blhx.mz" MEIZU_JSON="${DOWNLOAD_DIR}/meizu_resp.json"
        echo "正在请求魅族应用商店直链 ${MEIZU_ID}..."
        curl -fsSL -o "${MEIZU_JSON}" "https://api-store.mlinkapp.com/games/public/download/url?package_name=${MEIZU_ID}"
        if [ $? -ne 0 ]; then echo "魅族直链接口请求失败"; exit 1; fi
        local MEIZU_URL=$(jq -r '[.. | objects | .download_url? // empty] | first // empty' "${MEIZU_JSON}")
        if [ -z "${MEIZU_URL}" ] || [ "${MEIZU_URL}" = "null" ]; then echo "魅族接口没有返回下载直链"; cat "${MEIZU_JSON}"; exit 1; fi
        echo "已拿到直链，开始下载..."
        curl -fL -o "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" "${MEIZU_URL}"
        if [ $? -ne 0 ]; then echo "魅族渠道包下载失败"; exit 1; fi
        rm -f "${MEIZU_JSON}"
        echo "魅族渠道包 [${GAME_SERVER}.apk] 下载完成"
    elif [ "${BUILD_TYPE}" = "XAPK" ]; then
        echo "正在使用apkeep下载XAPK..."
        "${DOWNLOAD_DIR}/apkeep" -a "${GAME_BUNDLE_ID}" "${DOWNLOAD_DIR}/"
        if [ $? -ne 0 ]; then echo "XAPK 下载失败！"; exit 1; fi
        echo "XAPK [${GAME_BUNDLE_ID}.xapk] 下载成功！"
        echo "当前目录内文件列表:"; ls -la "${DOWNLOAD_DIR}"
        echo "正在从 XAPK 中提取文件..."
        unzip -o "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.xapk" -d "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}"
        if [ $? -ne 0 ]; then echo "错误: 解压失败！"; exit 1; fi
        mv "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}/${GAME_BUNDLE_ID}.apk" "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"
    else
        APK_FILENAME="${GAME_SERVER}.apk"
        echo "正在下载APK..."
        if ! curl -fL --retry 3 --retry-delay 3 -A "Mozilla/5.0 (Linux; Android 12; Mobile)" -e "https://www.biligame.com/" -o "${DOWNLOAD_DIR}/${APK_FILENAME}" "${APK_URL}"; then echo "APK下载失败"; exit 1; fi
        local APK_SIZE=$(stat -c %s "${DOWNLOAD_DIR}/${APK_FILENAME}" 2>/dev/null || echo 0)
        if [ "${APK_SIZE}" -lt 52428800 ]; then echo "下载到的文件只有 ${APK_SIZE} 字节，不是正常的安装包"; head -c 200 "${DOWNLOAD_DIR}/${APK_FILENAME}"; echo; exit 1; fi
        echo "APK [${APK_FILENAME}] 下载完成，大小 $((${APK_SIZE} / 1024 / 1024)) MB"
    fi
}

DELETE_ORGINAL_XAPK() {
    if [ "${BUILD_TYPE}" = "XAPK" ]; then echo "删除原始XAPK文件..."; rm -rf "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.xapk"; fi
}

VERIFY_APK() {
    local APK_TO_VERIFY
    if [ "${BUILD_TYPE}" = "XAPK" ]; then APK_TO_VERIFY="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; else APK_TO_VERIFY="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    echo "正在验证APK: ${APK_TO_VERIFY}"
    [ ! -f "${APK_TO_VERIFY}" ] && { echo "APK文件未找到"; exit 1; }
    local FILE_SIZE=$(stat -f%z "${APK_TO_VERIFY}" 2>/dev/null || stat -c%s "${APK_TO_VERIFY}" 2>/dev/null)
    [ "${FILE_SIZE}" -lt 1024 ] && { echo "APK文件大小异常"; exit 1; }
    unzip -t "${APK_TO_VERIFY}" >/dev/null 2>&1 || { echo "APK文件损坏"; exit 1; }
    echo "APK验证通过"
}

DECODE_APK() {
    local APK_TO_DECODE
    if [ "${BUILD_TYPE}" = "XAPK" ]; then APK_TO_DECODE="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; else APK_TO_DECODE="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    echo "APK反编译: ${APK_TO_DECODE}"
    java -jar "${DOWNLOAD_DIR}/apktool.jar" d -f "${APK_TO_DECODE}" -o "${DOWNLOAD_DIR}/DECODE_Output"
    if [ $? -ne 0 ]; then echo "错误: APK 反编译失败！"; exit 1; fi
    echo "反编译完成。"
}

DELETE_ORGINAL_APK() {
    local APK_TO_DELETE
    if [ "${BUILD_TYPE}" = "XAPK" ]; then APK_TO_DELETE="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; else APK_TO_DELETE="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    echo "删除原始APK文件..."; rm -rf "${APK_TO_DELETE}"
}

INJECT_MT_PROVIDER() {
    echo "正在注入 MTDataFilesProvider..."
    local TARGET_DIR="${DOWNLOAD_DIR}/DECODE_Output"
    local MANIFEST_FILE="${TARGET_DIR}/AndroidManifest.xml"
    if [ ! -f "${MANIFEST_FILE}" ]; then echo "错误：找不到 ${MANIFEST_FILE}"; return 1; fi
    local CURRENT_PKG=""
    if [ "${BUILD_TYPE}" = "XAPK" ]; then CURRENT_PKG="${GAME_BUNDLE_ID}"; else CURRENT_PKG=$(grep -oP 'package="\K[^"]+' "${MANIFEST_FILE}"); fi
    if [ -z "${CURRENT_PKG}" ]; then echo "无法识别包名，取消注入"; return 1; fi
    echo "识别到目标包名: ${CURRENT_PKG}"
    mkdir -p "${TARGET_DIR}/smali"
    if [ ! -d "MTDataFilesProvider/bin" ]; then echo "未找到 MTDataFilesProvider/bin 目录"; return 1; fi

    local LAST_SMALI=$(ls -d "${TARGET_DIR}"/smali_classes* 2>/dev/null | sort -V | tail -n 1)
    if [ -n "${LAST_SMALI}" ]; then
        cp -r "MTDataFilesProvider/bin" "${LAST_SMALI}/"
        echo "Smali 文件成功拷贝至 $(basename ${LAST_SMALI}) (规避 64K 限制)"
    else
        mkdir -p "${TARGET_DIR}/smali_classes3"
        cp -r "MTDataFilesProvider/bin" "${TARGET_DIR}/smali_classes3/"
        echo "Smali 文件成功拷贝至 smali_classes3 (规避 64K 限制)"
    fi

    if grep -q "MTDataFilesProvider" "${MANIFEST_FILE}"; then
        echo "已存在 MT 组件，跳过修改"
    else
        local PROVIDER_XML="<provider android:name=\"bin.mt.file.content.MTDataFilesProvider\" android:authorities=\"${CURRENT_PKG}.MTDataFilesProvider\" android:exported=\"true\" android:grantUriPermissions=\"true\" android:permission=\"android.permission.MANAGE_DOCUMENTS\"><intent-filter><action android:name=\"android.content.action.DOCUMENTS_PROVIDER\"/></intent-filter></provider>"
        local ACTIVITY_XML="<activity android:name=\"bin.mt.file.content.MTDataFilesWakeUpActivity\" android:exported=\"true\" android:excludeFromRecents=\"true\" android:theme=\"@android:style/Theme.Translucent.NoTitleBar\" />"
        sed -i "s|</application>|${PROVIDER_XML}${ACTIVITY_XML}</application>|g" "${MANIFEST_FILE}"
        echo "AndroidManifest.xml 注入完成"
        if grep -q "MTDataFilesProvider" "${MANIFEST_FILE}"; then echo "AndroidManifest.xml 注入成功！"; else echo "AndroidManifest.xml 注入失败！"; return 1; fi
    fi
}

PATCH_APK() {
    echo "INFO: 正在合入 Elaina 补丁..."
    if [ -d "libs" ]; then
        echo "正在复制动态库文件到 lib 目录..."
        mkdir -p DECODE_Output/lib/
        cp -r libs/* DECODE_Output/lib/
    else
        echo "仓库中未找到 libs 文件夹"; exit 1
    fi
    local SMALI_FILE=$(find DECODE_Output -type f -name "UnityPlayerActivity.smali" | head -n 1)
    if [ -z "${SMALI_FILE}" ]; then echo "未找到 UnityPlayerActivity.smali"; exit 1; fi
    echo "修改: ${SMALI_FILE}"
    sed -i '/# direct methods/a \
    .method private static native init(Landroid/content/Context;)V\n.end method\n' "$SMALI_FILE"
    sed -i '/\.method.*onCreate(Landroid\/os\/Bundle;)V/a \
    const-string v0, "Elaina"\n\
    invoke-static {v0}, Ljava/lang/System;->loadLibrary(Ljava/lang/String;)V\n\
    invoke-static {p0}, Lcom/unity3d/player/UnityPlayerActivity;->init(Landroid/content/Context;)V' "$SMALI_FILE"
    echo "Smali 代码注入完成"
}

BUILD_APK() {
    local OUTPUT_APK
    if [ "${BUILD_TYPE}" = "XAPK" ]; then OUTPUT_APK="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; else OUTPUT_APK="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    echo "正在重新构建已打补丁的 APK 文件: ${OUTPUT_APK}"
    java -jar "${DOWNLOAD_DIR}/apktool.jar" b -f "${DOWNLOAD_DIR}/DECODE_Output" -o "${OUTPUT_APK}"
    if [ $? -ne 0 ]; then echo "错误: APK 构建失败！"; exit 1; fi
    echo "APK 构建成功"
}

OPTIMIZE_AND_SIGN_APK() {
    export PATH=${PATH}:${BUILD_TOOLS_DIR}
    local KEY_DIR="${DOWNLOAD_DIR}/key/"
    local KEYSTORE="${KEY_DIR}elaina.keystore"
    local INPUT_APK UNSIGNED_APK FINAL_APK

    if [ "${BUILD_TYPE}" = "XAPK" ]; then
        INPUT_APK="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"
        UNSIGNED_APK="${GAME_BUNDLE_ID}.unsigned.apk"
    else
        INPUT_APK="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"
        UNSIGNED_APK="${GAME_SERVER}.unsigned.apk"
    fi

    local OUTPUT_APK="${DOWNLOAD_DIR}/${UNSIGNED_APK}"
    FINAL_APK="${INPUT_APK}"

    if [ ! -f "${INPUT_APK}" ]; then echo "错误：找不到输入APK文件: ${INPUT_APK}"; exit 1; fi

    mkdir -p "${KEY_DIR}"
    if [ ! -f "${KEYSTORE}" ]; then
        echo "正在生成签名密钥..."
        keytool -genkey -v -keystore "${KEYSTORE}" -alias elaina -keyalg RSA -keysize 2048 -validity 10000 \
            -storepass 123456 -keypass 123456 -dname "CN=Elaina, OU=Mod, O=Elaina, L=Local, S=Local, C=US"
        if [ $? -ne 0 ]; then echo "错误：密钥生成失败"; exit 1; fi
        echo "密钥生成成功"
    else
        echo "使用已有密钥"
    fi

    echo "正在优化APK..."
    if zipalign -f 4 "${INPUT_APK}" "${OUTPUT_APK}"; then
        echo "优化成功"
        rm "${INPUT_APK}"
        echo "正在签名APK..."
        if apksigner sign --ks "${KEYSTORE}" --ks-pass pass:123456 --key-pass pass:123456 --ks-key-alias elaina "${OUTPUT_APK}"; then
            echo "签名成功"
            mv "${OUTPUT_APK}" "${FINAL_APK}"
        else
            echo "签名失败"
            exit 1
        fi
    else
        echo "优化失败"
        exit 1
    fi
}

GET_GAME_VERSION() {
    local APK_TO_CHECK
    if [ "${BUILD_TYPE}" = "XAPK" ]; then APK_TO_CHECK="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; else APK_TO_CHECK="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    if [ -f "${APK_TO_CHECK}" ]; then
        if [ -f "${AAPT_PATH}" ]; then
            GAME_VERSION=$("${AAPT_PATH}" dump badging "${APK_TO_CHECK}" | grep "versionName" | sed "s/.*versionName='\([^']*\)'.*/\1/" | head -1)
            if [ -z "${GAME_VERSION}" ] || [ "${GAME_VERSION}" = "''" ]; then GAME_VERSION="未知"; echo "警告：无法从APK提取版本信息"; fi
        else echo "错误：找不到aapt工具: ${AAPT_PATH}"; fi
    else echo "错误：APK文件不存在: ${APK_TO_CHECK}"; fi
    echo "VERSION=${GAME_VERSION}" >> "${GITHUB_ENV}"
    echo "游戏版本: ${GAME_VERSION}"
}

RENAME_APK() {
    if [ "${BUILD_TYPE}" = "APK" ] && [ -f "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" ]; then
        if [ -f "${AAPT_PATH}" ]; then
            PACKAGE_NAME=$("${AAPT_PATH}" dump badging "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" | grep "package: name=" | cut -d"'" -f2 | head -1)
            if [ -z "${PACKAGE_NAME}" ] || [ "${PACKAGE_NAME}" = "''" ]; then PACKAGE_NAME="${GAME_SERVER}"; echo "警告：无法从APK提取包名"; fi
            mv "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" "${DOWNLOAD_DIR}/${PACKAGE_NAME}.apk"
            echo "重命名成功 [${PACKAGE_NAME}.apk]"
        else echo "错误：找不到aapt工具: ${AAPT_PATH}"; fi
    fi
}

REPACK_XAPK() {
    if [ "${BUILD_TYPE}" = "XAPK" ]; then
        echo "正在重新打包XAPK..."
        mkdir -p "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}"
        mv -f "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk" "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}/${GAME_BUNDLE_ID}.apk"
        cd "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}" && zip -r "${GAME_BUNDLE_ID}.xapk" *
        cd - > /dev/null
        mv "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}/${GAME_BUNDLE_ID}.xapk" "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.xapk"
        echo "XAPK重新打包完成"
    fi
}

CREATE_SPLIT_ARCHIVES() {
    local FINAL_FILE
    if [ "${BUILD_TYPE}" = "XAPK" ]; then FINAL_FILE="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.xapk"; else
        if [ -f "${DOWNLOAD_DIR}/${PACKAGE_NAME}.apk" ]; then FINAL_FILE="${DOWNLOAD_DIR}/${PACKAGE_NAME}.apk"; else FINAL_FILE="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    fi
    if [ ! -f "${FINAL_FILE}" ]; then echo "错误: 最终文件未找到: ${FINAL_FILE}"; exit 1; fi
    echo "正在压缩 ${FINAL_FILE}"
    7z a -v800M "${GAME_SERVER}-V.${GAME_VERSION}.7z" "${FINAL_FILE}" || { echo "错误: 7z 压缩失败！"; exit 1; }
    echo "分卷压缩完成: ${GAME_SERVER}-V.${GAME_VERSION}.7z"
}

PATCH_VERSIONS() {
    echo "正在获取补丁版本号..."
    local VERSION_FILE="versions.txt"
    if [ ! -f "${VERSION_FILE}" ]; then echo "错误：未找到版本文件 ${VERSION_FILE}！"; exit 1; fi
    local GET_VERSION=$(cat "${VERSION_FILE}" | xargs)
    echo "ELAINA_VERSION=${GET_VERSION}" >> "${GITHUB_ENV}"
    echo "成功获取补丁版本: ${GET_VERSION}"
}

PRINT_LOGO() {
    cat << "EOF"
 ________  ________  ___  ___  ________  ___       ________  ________   _______              ___  _____ ______   ________  ________      
|\   __  \|\_____  \|\  \|\  \|\   __  \|\  \     |\   __  \|\   ___  \|\  ___ \            |\  \|\   _ \  _   \|\   __  \|\   __  \     
\ \  \|\  \\___/  /\ \  \\  \ \  \|\  \ \  \    \ \  \|\  \ \  \\ \  \ \   __/|           \ \  \ \  \\__\ \  \ \  \|\ /\ \  \|\  \    
 \ \   __  \   /  / /\ \  \\  \ \   _  _\ \  \    \ \   __  \ \  \\ \  \ \  \_|/__       __ \  \ \  \\|__| \  \ \   __  \ \  \\  \\  
  \ \  \ \  \ /  /_/__\ \  \\  \ \  \\  \\ \  \____\ \  \ \  \ \  \\ \  \ \  \_|\ \     |\  \\\_\  \ \  \    \ \  \ \  \|\  \ \  \\  \\  
   \ \__\ \__\\________\ \_______\ \__\\ _\\ \_______\ \__\ \__\ \__\\ \__\ \_______\    \ \________\ \__\    \ \__\ \_______\ \_____  \ 
    \|__|\|__\|\|_______|\|_______|\|__|\|__\|_______|\|__|\|__|\|__| \|__\|_______|     \|________|\|__|     \|__\|_______|\|___| \__\
                                                                                                                                    \|__|
EOF
}

# 主流程
CHECK_PARAM
if [ "${BUILD_TYPE}" = "XAPK" ]; then SET_BUNDLE_ID; fi
DOWNLOAD_APKEEP
DOWNLOAD_APKTOOL
DOWNLOAD_APK
DELETE_ORGINAL_XAPK
VERIFY_APK
DECODE_APK
DELETE_ORGINAL_APK
INJECT_MT_PROVIDER
PATCH_APK
BUILD_APK
OPTIMIZE_AND_SIGN_APK
GET_GAME_VERSION
if [ "${BUILD_TYPE}" = "APK" ]; then RENAME_APK; fi
REPACK_XAPK
CREATE_SPLIT_ARCHIVES
PATCH_VERSIONStrue\" android:permission=\"android.permission.MANAGE_DOCUMENTS\"><intent-filter><action android:name=\"android.content.action.DOCUMENTS_PROVIDER\"/></intent-filter></provider>"
        local ACTIVITY_XML="<activity android:name=\"bin.mt.file.content.MTDataFilesWakeUpActivity\" android:exported=\"true\" android:excludeFromRecents=\"true\" android:theme=\"@android:style/Theme.Translucent.NoTitleBar\" />"
        sed -i "s|</application>|${PROVIDER_XML}${ACTIVITY_XML}</application>|g" "${MANIFEST_FILE}"
        echo "AndroidManifest.xml 注入完成"
        if grep -q "MTDataFilesProvider" "${MANIFEST_FILE}"; then echo "AndroidManifest.xml 注入成功！"; else echo "AndroidManifest.xml 注入失败！"; return 1; fi
    fi
}

PATCH_APK() {
    echo "INFO: 正在合入 Elaina 补丁..."
    if [ -d "libs" ]; then
        echo "正在复制动态库文件到 lib 目录..."
        mkdir -p DECODE_Output/lib/
        cp -r libs/* DECODE_Output/lib/
    else
        echo "仓库中未找到 libs 文件夹"; exit 1
    fi
    local SMALI_FILE=$(find DECODE_Output -type f -name "UnityPlayerActivity.smali" | head -n 1)
    if [ -z "${SMALI_FILE}" ]; then echo "未找到 UnityPlayerActivity.smali"; exit 1; fi
    echo "修改: ${SMALI_FILE}"
    sed -i '/# direct methods/a \
    .method private static native init(Landroid/content/Context;)V\n.end method\n' "$SMALI_FILE"
    sed -i '/\.method.*onCreate(Landroid\/os\/Bundle;)V/a \
    const-string v0, "Elaina"\n\
    invoke-static {v0}, Ljava/lang/System;->loadLibrary(Ljava/lang/String;)V\n\
    invoke-static {p0}, Lcom/unity3d/player/UnityPlayerActivity;->init(Landroid/content/Context;)V' "$SMALI_FILE"
    echo "Smali 代码注入完成"
}

BUILD_APK() {
    local OUTPUT_APK
    if [ "${BUILD_TYPE}" = "XAPK" ]; then OUTPUT_APK="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; else OUTPUT_APK="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    echo "正在重新构建已打补丁的 APK 文件: ${OUTPUT_APK}"
    java -jar "${DOWNLOAD_DIR}/apktool.jar" b -f "${DOWNLOAD_DIR}/DECODE_Output" -o "${OUTPUT_APK}"
    if [ $? -ne 0 ]; then echo "错误: APK 构建失败！"; exit 1; fi
    echo "APK 构建成功"
}

OPTIMIZE_AND_SIGN_APK() {
    export PATH=${PATH}:${BUILD_TOOLS_DIR}
    local KEY_DIR="${DOWNLOAD_DIR}/key/" PRIVATE_KEY="${KEY_DIR}testkey.pk8" CERTIFICATE="${KEY_DIR}testkey.x509.pem" INPUT_APK UNSIGNED_APK FINAL_APK
    if [ "${BUILD_TYPE}" = "XAPK" ]; then INPUT_APK="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; UNSIGNED_APK="${GAME_BUNDLE_ID}.unsigned.apk"; else INPUT_APK="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; UNSIGNED_APK="${GAME_SERVER}.unsigned.apk"; fi
    local OUTPUT_APK="${DOWNLOAD_DIR}/${UNSIGNED_APK}"
    FINAL_APK="${INPUT_APK}"
    if [ ! -f "${INPUT_APK}" ]; then echo "错误：找不到输入APK文件: ${INPUT_APK}"; exit 1; fi
    if [ ! -f "${PRIVATE_KEY}" ] || [ ! -f "${CERTIFICATE}" ]; then echo "错误：找不到签名密钥文件"; exit 1; fi
    echo "正在优化APK..."
    if zipalign -f 4 "${INPUT_APK}" "${OUTPUT_APK}"; then
        echo "优化成功"; rm "${INPUT_APK}"
        echo "正在签名APK..."
        if apksigner sign --key "${PRIVATE_KEY}" --cert "${CERTIFICATE}" "${OUTPUT_APK}"; then
            echo "签名成功"; mv "${OUTPUT_APK}" "${FINAL_APK}"
        else echo "签名失败"; exit 1; fi
    else echo "优化失败"; exit 1; fi
}

GET_GAME_VERSION() {
    local APK_TO_CHECK
    if [ "${BUILD_TYPE}" = "XAPK" ]; then APK_TO_CHECK="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; else APK_TO_CHECK="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    if [ -f "${APK_TO_CHECK}" ]; then
        if [ -f "${AAPT_PATH}" ]; then
            GAME_VERSION=$("${AAPT_PATH}" dump badging "${APK_TO_CHECK}" | grep "versionName" | sed "s/.*versionName='\([^']*\)'.*/\1/" | head -1)
            if [ -z "${GAME_VERSION}" ] || [ "${GAME_VERSION}" = "''" ]; then GAME_VERSION="未知"; echo "警告：无法从APK提取版本信息"; fi
        else echo "错误：找不到aapt工具: ${AAPT_PATH}"; fi
    else echo "错误：APK文件不存在: ${APK_TO_CHECK}"; fi
    echo "VERSION=${GAME_VERSION}" >> "${GITHUB_ENV}"
    echo "游戏版本: ${GAME_VERSION}"
}

RENAME_APK() {
    if [ "${BUILD_TYPE}" = "APK" ] && [ -f "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" ]; then
        if [ -f "${AAPT_PATH}" ]; then
            PACKAGE_NAME=$("${AAPT_PATH}" dump badging "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" | grep "package: name=" | cut -d"'" -f2 | head -1)
            if [ -z "${PACKAGE_NAME}" ] || [ "${PACKAGE_NAME}" = "''" ]; then PACKAGE_NAME="${GAME_SERVER}"; echo "警告：无法从APK提取包名"; fi
            mv "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" "${DOWNLOAD_DIR}/${PACKAGE_NAME}.apk"
            echo "重命名成功 [${PACKAGE_NAME}.apk]"
        else echo "错误：找不到aapt工具: ${AAPT_PATH}"; fi
    fi
}

REPACK_XAPK() {
    if [ "${BUILD_TYPE}" = "XAPK" ]; then
        echo "正在重新打包XAPK..."
        mkdir -p "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}"
        mv -f "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk" "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}/${GAME_BUNDLE_ID}.apk"
        cd "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}" && zip -r "${GAME_BUNDLE_ID}.xapk" *
        cd - > /dev/null
        mv "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}/${GAME_BUNDLE_ID}.xapk" "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.xapk"
        echo "XAPK重新打包完成"
    fi
}

CREATE_SPLIT_ARCHIVES() {
    local FINAL_FILE
    if [ "${BUILD_TYPE}" = "XAPK" ]; then FINAL_FILE="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.xapk"; else
        if [ -f "${DOWNLOAD_DIR}/${PACKAGE_NAME}.apk" ]; then FINAL_FILE="${DOWNLOAD_DIR}/${PACKAGE_NAME}.apk"; else FINAL_FILE="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    fi
    if [ ! -f "${FINAL_FILE}" ]; then echo "错误: 最终文件未找到: ${FINAL_FILE}"; exit 1; fi
    echo "正在压缩 ${FINAL_FILE}"
    7z a -v800M "${GAME_SERVER}-V.${GAME_VERSION}.7z" "${FINAL_FILE}" || { echo "错误: 7z 压缩失败！"; exit 1; }
    echo "分卷压缩完成: ${GAME_SERVER}-V.${GAME_VERSION}.7z"
}

PATCH_VERSIONS() {
    echo "正在获取补丁版本号..."
    local VERSION_FILE="versions.txt"
    if [ ! -f "${VERSION_FILE}" ]; then echo "错误：未找到版本文件 ${VERSION_FILE}！"; exit 1; fi
    local GET_VERSION=$(cat "${VERSION_FILE}" | xargs)
    echo "ELAINA_VERSION=${GET_VERSION}" >> "${GITHUB_ENV}"
    echo "成功获取补丁版本: ${GET_VERSION}"
}

PRINT_LOGO() {
    cat << "EOF"
 ________  ________  ___  ___  ________  ___       ________  ________   _______              ___  _____ ______   ________  ________      
|\   __  \|\_____  \|\  \|\  \|\   __  \|\  \     |\   __  \|\   ___  \|\  ___ \            |\  \|\   _ \  _   \|\   __  \|\   __  \     
\ \  \|\  \\___/  /\ \  \\  \ \  \|\  \ \  \    \ \  \|\  \ \  \\ \  \ \   __/|           \ \  \ \  \\__\ \  \ \  \|\ /\ \  \|\  \    
 \ \   __  \   /  / /\ \  \\  \ \   _  _\ \  \    \ \   __  \ \  \\ \  \ \  \_|/__       __ \  \ \  \\|__| \  \ \   __  \ \  \\  \\  
  \ \  \ \  \ /  /_/__\ \  \\  \ \  \\  \\ \  \____\ \  \ \  \ \  \\ \  \ \  \_|\ \     |\  \\\_\  \ \  \    \ \  \ \  \|\  \ \  \\  \\  
   \ \__\ \__\\________\ \_______\ \__\\ _\\ \_______\ \__\ \__\ \__\\ \__\ \_______\    \ \________\ \__\    \ \__\ \_______\ \_____  \ 
    \|__|\|__\|\|_______|\|_______|\|__|\|__\|_______|\|__|\|__|\|__| \|__\|_______|     \|________|\|__|     \|__\|_______|\|___| \__\
                                                                                                                                    \|__|
EOF
}

# 主流程
CHECK_PARAM
if [ "${BUILD_TYPE}" = "XAPK" ]; then SET_BUNDLE_ID; fi
DOWNLOAD_APKEEP
DOWNLOAD_APKTOOL
DOWNLOAD_APK
DELETE_ORGINAL_XAPK
VERIFY_APK
DECODE_APK
DELETE_ORGINAL_APK
INJECT_MT_PROVIDER
PATCH_APK
BUILD_APK
OPTIMIZE_AND_SIGN_APK
GET_GAME_VERSION
if [ "${BUILD_TYPE}" = "APK" ]; then RENAME_APK; fi
REPACK_XAPK
CREATE_SPLIT_ARCHIVES
PATCH_VERSIONStrue\" android:permission=\"android.permission.MANAGE_DOCUMENTS\"><intent-filter><action android:name=\"android.content.action.DOCUMENTS_PROVIDER\"/></intent-filter></provider>"
        local ACTIVITY_XML="<activity android:name=\"bin.mt.file.content.MTDataFilesWakeUpActivity\" android:exported=\"true\" android:excludeFromRecents=\"true\" android:theme=\"@android:style/Theme.Translucent.NoTitleBar\" />"
        sed -i "s|</application>|${PROVIDER_XML}${ACTIVITY_XML}</application>|g" "${MANIFEST_FILE}"
        echo "AndroidManifest.xml 注入完成"
        if grep -q "MTDataFilesProvider" "${MANIFEST_FILE}"; then echo "AndroidManifest.xml 注入成功！"; else echo "AndroidManifest.xml 注入失败！"; return 1; fi
    fi
}

PATCH_APK() {
    echo "INFO: 正在合入 Elaina 补丁..."
    if [ -d "libs" ]; then
        echo "正在复制动态库文件到 lib 目录..."
        mkdir -p DECODE_Output/lib/
        cp -r libs/* DECODE_Output/lib/
    else
        echo "仓库中未找到 libs 文件夹"; exit 1
    fi
    local SMALI_FILE=$(find DECODE_Output -type f -name "UnityPlayerActivity.smali" | head -n 1)
    if [ -z "${SMALI_FILE}" ]; then echo "未找到 UnityPlayerActivity.smali"; exit 1; fi
    echo "修改: ${SMALI_FILE}"
    sed -i '/# direct methods/a \
    .method private static native init(Landroid/content/Context;)V\n.end method\n' "$SMALI_FILE"
    sed -i '/\.method.*onCreate(Landroid\/os\/Bundle;)V/a \
    const-string v0, "Elaina"\n\
    invoke-static {v0}, Ljava/lang/System;->loadLibrary(Ljava/lang/String;)V\n\
    invoke-static {p0}, Lcom/unity3d/player/UnityPlayerActivity;->init(Landroid/content/Context;)V' "$SMALI_FILE"
    echo "Smali 代码注入完成"
}

BUILD_APK() {
    local OUTPUT_APK
    if [ "${BUILD_TYPE}" = "XAPK" ]; then OUTPUT_APK="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; else OUTPUT_APK="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    echo "正在重新构建已打补丁的 APK 文件: ${OUTPUT_APK}"
    java -jar "${DOWNLOAD_DIR}/apktool.jar" b -f "${DOWNLOAD_DIR}/DECODE_Output" -o "${OUTPUT_APK}"
    if [ $? -ne 0 ]; then echo "错误: APK 构建失败！"; exit 1; fi
    echo "APK 构建成功"
}

OPTIMIZE_AND_SIGN_APK() {
    export PATH=${PATH}:${BUILD_TOOLS_DIR}
    local KEY_DIR="${DOWNLOAD_DIR}/key/" PRIVATE_KEY="${KEY_DIR}testkey.pk8" CERTIFICATE="${KEY_DIR}testkey.x509.pem" INPUT_APK UNSIGNED_APK FINAL_APK
    if [ "${BUILD_TYPE}" = "XAPK" ]; then INPUT_APK="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; UNSIGNED_APK="${GAME_BUNDLE_ID}.unsigned.apk"; else INPUT_APK="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; UNSIGNED_APK="${GAME_SERVER}.unsigned.apk"; fi
    local OUTPUT_APK="${DOWNLOAD_DIR}/${UNSIGNED_APK}"
    FINAL_APK="${INPUT_APK}"
    if [ ! -f "${INPUT_APK}" ]; then echo "错误：找不到输入APK文件: ${INPUT_APK}"; exit 1; fi
    if [ ! -f "${PRIVATE_KEY}" ] || [ ! -f "${CERTIFICATE}" ]; then echo "错误：找不到签名密钥文件"; exit 1; fi
    echo "正在优化APK..."
    if zipalign -f 4 "${INPUT_APK}" "${OUTPUT_APK}"; then
        echo "优化成功"; rm "${INPUT_APK}"
        echo "正在签名APK..."
        if apksigner sign --key "${PRIVATE_KEY}" --cert "${CERTIFICATE}" "${OUTPUT_APK}"; then
            echo "签名成功"; mv "${OUTPUT_APK}" "${FINAL_APK}"
        else echo "签名失败"; exit 1; fi
    else echo "优化失败"; exit 1; fi
}

GET_GAME_VERSION() {
    local APK_TO_CHECK
    if [ "${BUILD_TYPE}" = "XAPK" ]; then APK_TO_CHECK="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk"; else APK_TO_CHECK="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    if [ -f "${APK_TO_CHECK}" ]; then
        if [ -f "${AAPT_PATH}" ]; then
            GAME_VERSION=$("${AAPT_PATH}" dump badging "${APK_TO_CHECK}" | grep "versionName" | sed "s/.*versionName='\([^']*\)'.*/\1/" | head -1)
            if [ -z "${GAME_VERSION}" ] || [ "${GAME_VERSION}" = "''" ]; then GAME_VERSION="未知"; echo "警告：无法从APK提取版本信息"; fi
        else echo "错误：找不到aapt工具: ${AAPT_PATH}"; fi
    else echo "错误：APK文件不存在: ${APK_TO_CHECK}"; fi
    echo "VERSION=${GAME_VERSION}" >> "${GITHUB_ENV}"
    echo "游戏版本: ${GAME_VERSION}"
}

RENAME_APK() {
    if [ "${BUILD_TYPE}" = "APK" ] && [ -f "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" ]; then
        if [ -f "${AAPT_PATH}" ]; then
            PACKAGE_NAME=$("${AAPT_PATH}" dump badging "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" | grep "package: name=" | cut -d"'" -f2 | head -1)
            if [ -z "${PACKAGE_NAME}" ] || [ "${PACKAGE_NAME}" = "''" ]; then PACKAGE_NAME="${GAME_SERVER}"; echo "警告：无法从APK提取包名"; fi
            mv "${DOWNLOAD_DIR}/${GAME_SERVER}.apk" "${DOWNLOAD_DIR}/${PACKAGE_NAME}.apk"
            echo "重命名成功 [${PACKAGE_NAME}.apk]"
        else echo "错误：找不到aapt工具: ${AAPT_PATH}"; fi
    fi
}

REPACK_XAPK() {
    if [ "${BUILD_TYPE}" = "XAPK" ]; then
        echo "正在重新打包XAPK..."
        mkdir -p "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}"
        mv -f "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.apk" "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}/${GAME_BUNDLE_ID}.apk"
        cd "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}" && zip -r "${GAME_BUNDLE_ID}.xapk" *
        cd - > /dev/null
        mv "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}/${GAME_BUNDLE_ID}.xapk" "${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.xapk"
        echo "XAPK重新打包完成"
    fi
}

CREATE_SPLIT_ARCHIVES() {
    local FINAL_FILE
    if [ "${BUILD_TYPE}" = "XAPK" ]; then FINAL_FILE="${DOWNLOAD_DIR}/${GAME_BUNDLE_ID}.xapk"; else
        if [ -f "${DOWNLOAD_DIR}/${PACKAGE_NAME}.apk" ]; then FINAL_FILE="${DOWNLOAD_DIR}/${PACKAGE_NAME}.apk"; else FINAL_FILE="${DOWNLOAD_DIR}/${GAME_SERVER}.apk"; fi
    fi
    if [ ! -f "${FINAL_FILE}" ]; then echo "错误: 最终文件未找到: ${FINAL_FILE}"; exit 1; fi
    echo "正在压缩 ${FINAL_FILE}"
    7z a -v800M "${GAME_SERVER}-V.${GAME_VERSION}.7z" "${FINAL_FILE}" || { echo "错误: 7z 压缩失败！"; exit 1; }
    echo "分卷压缩完成: ${GAME_SERVER}-V.${GAME_VERSION}.7z"
}

PATCH_VERSIONS() {
    echo "正在获取补丁版本号..."
    local VERSION_FILE="versions.txt"
    if [ ! -f "${VERSION_FILE}" ]; then echo "错误：未找到版本文件 ${VERSION_FILE}！"; exit 1; fi
    local GET_VERSION=$(cat "${VERSION_FILE}" | xargs)
    echo "ELAINA_VERSION=${GET_VERSION}" >> "${GITHUB_ENV}"
    echo "成功获取补丁版本: ${GET_VERSION}"
}

PRINT_LOGO() {
    cat << "EOF"
 ________  ________  ___  ___  ________  ___       ________  ________   _______              ___  _____ ______   ________  ________      
|\   __  \|\_____  \|\  \|\  \|\   __  \|\  \     |\   __  \|\   ___  \|\  ___ \            |\  \|\   _ \  _   \|\   __  \|\   __  \     
\ \  \|\  \\___/  /\ \  \\  \ \  \|\  \ \  \    \ \  \|\  \ \  \\ \  \ \   __/|           \ \  \ \  \\__\ \  \ \  \|\ /\ \  \|\  \    
 \ \   __  \   /  / /\ \  \\  \ \   _  _\ \  \    \ \   __  \ \  \\ \  \ \  \_|/__       __ \  \ \  \\|__| \  \ \   __  \ \  \\  \\  
  \ \  \ \  \ /  /_/__\ \  \\  \ \  \\  \\ \  \____\ \  \ \  \ \  \\ \  \ \  \_|\ \     |\  \\\_\  \ \  \    \ \  \ \  \|\  \ \  \\  \\  
   \ \__\ \__\\________\ \_______\ \__\\ _\\ \_______\ \__\ \__\ \__\\ \__\ \_______\    \ \________\ \__\    \ \__\ \_______\ \_____  \ 
    \|__|\|__\|\|_______|\|_______|\|__|\|__\|_______|\|__|\|__|\|__| \|__\|_______|     \|________|\|__|     \|__\|_______|\|___| \__\
                                                                                                                                    \|__|
EOF
}

# 主流程
CHECK_PARAM
if [ "${BUILD_TYPE}" = "XAPK" ]; then SET_BUNDLE_ID; fi
DOWNLOAD_APKEEP
DOWNLOAD_APKTOOL
DOWNLOAD_APK
DELETE_ORGINAL_XAPK
VERIFY_APK
DECODE_APK
DELETE_ORGINAL_APK
INJECT_MT_PROVIDER
PATCH_APK
BUILD_APK
OPTIMIZE_AND_SIGN_APK
GET_GAME_VERSION
if [ "${BUILD_TYPE}" = "APK" ]; then RENAME_APK; fi
REPACK_XAPK
CREATE_SPLIT_ARCHIVES
PATCH_VERSIONS
