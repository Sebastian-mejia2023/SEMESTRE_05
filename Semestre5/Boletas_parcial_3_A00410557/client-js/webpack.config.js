// configuracion de Webpack: empaqueta el cliente web para el navegador
const path = require("path");
const HtmlWebpackPlugin = require("html-webpack-plugin");

module.exports = {
    target: "web",
    entry: "./src/index.js",
    output: {
        path: path.resolve(__dirname, "dist"),
        filename: "bundle.[contenthash].js",
        publicPath: "/",
        clean: true
    },
    module: {
        rules: [
            {
                test: /\.css$/i,
                use: ["style-loader", "css-loader"]
            }
        ]
    },
    plugins: [
        new HtmlWebpackPlugin({ template: "./src/index.html" })
    ],
    resolve: {
        // Ice trae ramas de Node que no se usan en el navegador
        fallback: {
            net: false,
            fs: false
        }
    },
    devServer: {
        port: 3000,
        host: "0.0.0.0",
        hot: true,
        open: false,
        allowedHosts: "all"
    },
    devtool: "source-map",
    performance: {
        hints: false
    }
};
