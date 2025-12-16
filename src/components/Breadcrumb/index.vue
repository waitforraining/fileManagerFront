<template>
<el-breadcrumb class="app-breadcrumb" separator="/">
    <transition-group name="breadcrumb">
        <el-breadcrumb-item v-for="(item, index) in baseLevelList" :key="item.path">
            <span @click="handleLink(item)" class="crumb-dynamic-item"> {{ item.meta.title }}</span>
        </el-breadcrumb-item>
        <el-breadcrumb-item v-for="(item, index) in dynamicLevelList" :key="`dynamic-${index}`">
            <span @click="handleLink(item)" class="crumb-dynamic-item"> {{ item.meta.title }}</span>
        </el-breadcrumb-item>
    </transition-group>
</el-breadcrumb>
</template>

<script>
import {
    title
} from '@/settings';
import pathToRegexp from 'path-to-regexp'

export default {
    data() {
        return {
            baseLevelList: [], // 原有基础面包屑
            dynamicLevelList: [], // 动态路由参数面包屑（必须声明，初始值为空数组）
            levelList: null
        }
    },
    watch: {
        $route: {
            // 核心：路由变化时执行
            handler(route) { // route 就是最新的 $route，无需手动传 this.$route
                this.getBreadcrumb(route)
            },
            immediate: true, // 页面初始化时（created 之前）就执行一次，保证首次加载有面包屑
        }
    },
    created() {
        this.getBreadcrumb(this.$route)
    },
    methods: {
        getBreadcrumb(route) {
            // only show routes with meta.title
            this.baseLevelList = route.matched.filter(item => item.meta && item.meta.title)
            console.log('Base Level List:', this.baseLevelList)
            // 2. 解析动态路由参数（bucket + folderPath）
            const {
                bucket,
                folderPath = []
            } = this.$route.params
            this.dynamicLevelList = []
            console.log('bucket:', bucket)
            console.log('folderPath:', folderPath)

            // 3. 拼接 bucket（如果有）
            if (bucket) {
                if (bucket != 'index') {
                    this.dynamicLevelList.push({
                        // 适配 handleLink 的核心属性
                        path: `/form/${bucket}`, // bucket 对应的实际跳转路径
                        meta: {
                            title: bucket
                        }, // 展示的文本（和纯字符串一致）
                    })
                }
            }

            // 4. 拼接 folderPath（多级路径，如 文档资料 / 需求文档）
            if (Array.isArray(folderPath) && folderPath.length) {
                let currentPath = `/form/${bucket}` // 基础路径（基于bucket）
                folderPath.forEach(folder => {
                    currentPath += `/${folder}` // 拼接多级路径
                    this.dynamicLevelList.push({
                        path: currentPath, // 每级文件夹对应的实际跳转路径
                        meta: {
                            title: folder
                        } // 展示的文件夹名称
                    })
                })
            }
        },
        isDashboard(route) {
            const name = route && route.name
            if (!name) {
                return false
            }
            return name.trim().toLocaleLowerCase() === 'Dashboard'.toLocaleLowerCase()
        },
        pathCompile(path) {
            // To solve this problem https://github.com/PanJiaChen/vue-element-admin/issues/561
            const {
                params
            } = this.$route
            var toPath = pathToRegexp.compile(path)
            return toPath(params)
        },
        handleLink(item) {
            const {
                redirect,
                path
            } = item
            console.log('Handle Link Item:', item)
            console.log('Redirect:', redirect)
            if (redirect) {
                this.$router.push(redirect)
                return
            }
            this.$router.push(this.pathCompile(path))
        }
    }
}
</script>

<style lang="scss" scoped>
.app-breadcrumb.el-breadcrumb {
    display: inline-block;
    font-size: 14px;
    line-height: 50px;
    margin-left: 8px;

    .no-redirect {
        color: #97a8be;
        cursor: text;
    }
}

/* 动态面包屑可点击项样式（核心） */
.crumb-dynamic-item {
    cursor: pointer;
    /* 鼠标手型，提示可点击 */
    color: #606266;
    /* 默认文字颜色 */
    padding: 2px 4px;
    /* 增加点击区域，提升体验 */
    border-radius: 2px;
    /* 圆角，视觉更柔和 */
    transition: all 0.2s ease;
    /* 过渡动画，hover效果更丝滑 */
}

/* 鼠标悬浮选中效果（可选多种样式，按需选） */
/* 效果1：文字变色 + 下划线（推荐，简洁） */
.crumb-dynamic-item:hover {
    color: #409eff;
    /* Element UI 主色调，和框架统一 */
    text-decoration: underline;
}
</style>
