module TimeFormat {
    function seconds(value) {
        var total = value.toNumber();
        if (total < 60) {
            return total.format("%d") + "s";
        }
        return (total / 60).format("%d") + "m";
    }
}
